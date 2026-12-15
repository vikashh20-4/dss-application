import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../config/active_config.dart';
import '../config/app_config.dart';
import '../core/favourites_store.dart';
import '../core/geo_area.dart';
import '../core/network/api_env.dart';
import '../core/network/api_headers.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text_styles.dart';
import '../models/api_result.dart';
import '../models/flood_library.dart';
import '../models/geo_point.dart';
import '../models/geo_shape.dart';
import '../models/rain_area.dart';
import '../models/terrain_profile.dart';
import '../models/weather.dart';
import '../services/area_rainfall_service.dart';
import '../services/flood_service.dart';
import '../services/geojson_service.dart';
import '../services/terrain_service.dart';
import '../services/vector_layer_support.dart';
import '../services/weather_service.dart';
import '../widgets/app_screen_header.dart';
import '../widgets/area_rainfall_card.dart';
import '../widgets/basemap_selector.dart';
import '../widgets/flood_library_card.dart';
import '../widgets/geo_polygon_layer.dart';
import '../widgets/map_compass.dart';
import '../widgets/map_drawn_line.dart';
import '../widgets/map_layers_sheet.dart';
import '../widgets/map_legend.dart';
import '../widgets/map_point_chooser.dart';
import '../widgets/map_point_labels.dart';
import '../widgets/map_point_popup.dart';
import '../widgets/map_tool_panel.dart';
import '../widgets/rain_map_switch_card.dart';
import '../widgets/raster_overlay_layer.dart';
import '../widgets/station_badge.dart';
import '../widgets/weather_forecast_table.dart';
import '../widgets/weather_time_slider.dart';
import 'forecast_station_detail_screen.dart';
import 'rtdas_detail_screen.dart';

/// The Basin Map Explorer: real tiles (flutter_map) with config-driven layers
/// (RTDAS + forecasting stations today; vector basin/river/boundary layers
/// next), the rainfall forecast overlay, and the point forecast table.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();

  late int _basemapIndex;
  bool _showLayers = false;
  MapLayerTab _layersTab = MapLayerTab.layers; // the open tab of the panel

  // Which layers are on (by layer id), and the points loaded for each
  // point-layer (loaded lazily the first time a layer is turned on).
  late Map<String, bool> _enabled;
  final Map<String, List<GeoPoint>> _layerPoints = {};
  final Set<String> _loading = {}; // point layer ids currently loading
  // One download per file, shared by the layers that read the same file
  // (the station-type layers all read the one station list).
  final Map<String, Future<ApiResult>> _fileLoads = {};
  bool _fittedToData = false;

  // Built vector-tile layer widgets (river/basin/boundaries), mobile only.
  final Map<String, Widget> _vectorLayers = {};
  final Set<String> _vectorBuilding = {};

  // Area shapes for polygon layers (catchments, soil), loaded when turned on.
  final Map<String, List<GeoShape>> _layerShapes = {};

  // Set from the Layers panel: how see-through each layer is (1 = solid,
  // missing = 1) and whether a layer's names are shown.
  Map<String, double> _opacity = {};
  Map<String, bool> _labelsOn = {};

  // Weather (rainfall overlay + tap-for-forecast), all through the proxy.
  bool _rainfallOn = false;
  late DateTime _weatherTime; // the 3-hour forecast step we show
  late DateTime _minTime; // slider start
  late DateTime _maxTime; // slider end (newest step the model has)
  bool _playing = false; // auto-advancing the slider
  Timer? _playTimer;

  // How far back the slider (and the point table) reach from the latest step.
  static const Duration _sliderSpan = Duration(days: 6);

  // The drawing tools (Measure distance / Ground profile). Null = no tool.
  MapTool? _tool;
  List<LatLng> _toolPoints = [];
  TerrainProfile? _profile;
  bool _profileLoading = false;
  bool _profileFailed = false;
  int _profileRequest = 0; // so an old, slow answer is ignored

  // The flood extent library (Flood maps tab): the discharge slider.
  FloodLibrary? _floodLibrary;
  bool _floodLoading = false;
  bool _floodFailed = false;
  bool _floodOn = false;
  bool _floodWaterLevel = false; // false = depth picture
  int _floodIndex = 0;

  // The card of a tapped marker, or the list when several share one spot.
  MapPointChoice? _picked;
  List<MapPointChoice> _nearby = const [];

  // The rainfall forecast card of a tapped basin or catchment.
  RainArea? _rainArea;

  // The forecast table for a tapped point on the map.
  LatLng? _tapPoint;
  List<WeatherPoint> _tapForecast = const [];
  bool _tapLoading = false;
  bool _tapFailed = false;

  @override
  void initState() {
    super.initState();
    // Start on the basemap the config asks for (e.g. Grey), not the first one.
    final idx = activeConfig.basemaps.indexWhere(
      (b) => b.name == activeConfig.defaultBasemap,
    );
    _basemapIndex = idx < 0 ? 0 : idx;
    _resetLayers();
    _maxTime = nearest3HourForecastTime();
    _minTime = _maxTime.subtract(_sliderSpan);
    _weatherTime = _maxTime;
    _loadLatestWeatherTime();
    FavouritesStore.instance.addListener(_onFavouritesChanged);
    if (hasFloodLibrary) _loadFloodLibrary();
  }

  void _onFavouritesChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _playTimer?.cancel();
    FavouritesStore.instance.removeListener(_onFavouritesChanged);
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Layers
  // ---------------------------------------------------------------------------

  void _resetLayers() {
    setState(() {
      _enabled = {
        for (final layer in activeConfig.mapLayers)
          layer.id: layer.defaultEnabled || layer.alwaysOn,
      };
      _opacity = {};
      _labelsOn = {};
      _floodOn = false;
      _rainArea = null;
    });
    _loadEnabledLayers(); // default layers that were off need loading again
  }

  /// Turns off every layer the user can turn off (always-on ones stay).
  void _turnOffAllLayers() {
    setState(() {
      for (final layer in activeConfig.mapLayers) {
        if (!layer.alwaysOn) _enabled[layer.id] = false;
      }
      _floodOn = false;
      _rainArea = null;
    });
  }

  // ---------------------------------------------------------------------------
  // Flood extent library (the discharge slider in the Flood maps tab)
  // ---------------------------------------------------------------------------

  Future<void> _loadFloodLibrary() async {
    setState(() {
      _floodLoading = true;
      _floodFailed = false;
    });
    final library = await fetchFloodLibrary();
    if (!mounted) return;
    setState(() {
      _floodLoading = false;
      _floodLibrary = library;
      _floodFailed = library == null;
      // Start on 850 m³/s, like the portal.
      if (library != null) _floodIndex = library.indexOf(850);
    });
  }

  /// The flood library picture as a raster layer, or null when it is off.
  /// Its title and classes fill the legend.
  MapLayerConfig? _floodLibraryLayer(AppConfig config) {
    final library = _floodLibrary;
    if (!_floodOn || library == null) return null;
    final flow = library.flows[_floodIndex];
    final texts = config.floodLibrary;
    final title = _floodWaterLevel ? texts.waterLevelLegend : texts.depthLegend;
    final note = texts.legendNote.replaceAll('{q}', flow.dischargeText);
    return MapLayerConfig(
      id: 'flood-library',
      title: '$title · $note',
      group: texts.title,
      kind: MapLayerKind.rasterTile,
      path: floodTilePath(flow, waterLevel: _floodWaterLevel),
      opacity: 0.9,
      color: AppColors.brandBlue,
      tab: MapLayerTab.flood,
      classes: _floodWaterLevel ? floodWaterLevelClasses : floodDepthClasses,
    );
  }

  Widget _floodPanel(AppConfig config) {
    return FloodLibraryCard(
      texts: config.floodLibrary,
      library: _floodLibrary,
      loading: _floodLoading,
      failed: _floodFailed,
      isOn: _floodOn,
      showsWaterLevel: _floodWaterLevel,
      flowIndex: _floodIndex,
      onToggle: (on) => setState(() => _floodOn = on),
      onWaterLevelChanged: (wse) => setState(() {
        _floodWaterLevel = wse;
        _floodOn = true; // picking a view also shows it
      }),
      onFlowChanged: (i) => setState(() {
        _floodIndex = i;
        _floodOn = true;
      }),
      onRetry: _loadFloodLibrary,
    );
  }

  void _onOpacityChanged(String id, double value) {
    setState(() => _opacity[id] = value);
  }

  void _onLabelsChanged(String id, bool value) {
    setState(() => _labelsOn[id] = value);
  }

  /// True if this layer's names should be drawn on the map.
  bool _showsLabels(MapLayerConfig layer) =>
      _labelsOn[layer.id] ?? layer.showLabels;

  /// Wraps a layer's map widget so the opacity chosen in the panel applies.
  Widget _withOpacity(MapLayerConfig layer, Widget child) {
    final value = _opacity[layer.id] ?? 1;
    if (value >= 1) return child;
    return Opacity(opacity: value, child: child);
  }

  /// Moves the map to show the whole layer, then closes the Layers panel.
  void _zoomToLayer(MapLayerConfig layer) {
    final bounds = _layerBounds(layer);
    if (bounds == null) return;
    _closeLayers();
    _mapController.fitCamera(
      CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(40)),
    );
  }

  /// The area a layer covers: measured from its loaded points / shapes, or
  /// taken from config, or (for basin tile layers) the map's start area.
  LatLngBounds? _layerBounds(MapLayerConfig layer) {
    final latLngs = <LatLng>[
      for (final p in _layerPoints[layer.id] ?? const <GeoPoint>[])
        if (p.lat != 0 || p.lng != 0) LatLng(p.lat, p.lng),
      for (final s in _layerShapes[layer.id] ?? const <GeoShape>[])
        ...s.outline,
    ];
    if (latLngs.isNotEmpty) return LatLngBounds.fromPoints(latLngs);
    final box = layer.bounds ?? activeConfig.mapStartBounds;
    if (box == null) return null;
    return LatLngBounds(
      LatLng(box.south, box.west),
      LatLng(box.north, box.east),
    );
  }

  /// Loads / builds every layer that is currently enabled.
  void _loadEnabledLayers() {
    for (final layer in activeConfig.mapLayers) {
      if (!(_enabled[layer.id] ?? false)) continue;
      _startLayer(layer);
    }
  }

  /// Starts loading whatever a layer needs, by its kind. Raster tiles need no
  /// loading: the map fetches them itself while drawing.
  void _startLayer(MapLayerConfig layer) {
    switch (layer.kind) {
      case MapLayerKind.point:
        _loadLayer(layer);
        if (layer.opensRainfall) preloadCatchmentAreas(layer);
      case MapLayerKind.vectorTile:
        _buildVector(layer);
      case MapLayerKind.polygon:
        _loadShapes(layer);
      case MapLayerKind.line:
      case MapLayerKind.rasterTile:
        break;
    }
  }

  /// Loads the area shapes of a polygon layer (once).
  Future<void> _loadShapes(MapLayerConfig layer) async {
    if (_layerShapes.containsKey(layer.id) || _loading.contains(layer.id)) {
      return;
    }
    _loading.add(layer.id);
    final result = await _loadFile(layer.path);
    if (!mounted) return;
    _loading.remove(layer.id);
    if (!result.ok) return; // leave the base map; just show nothing
    setState(() => _layerShapes[layer.id] = parseGeoShapes(result.data));
  }

  /// Downloads a GeoJSON file once, even when several layers ask for it.
  /// A failed download is forgotten, so turning the layer on again retries.
  Future<ApiResult> _loadFile(String path) async {
    final result = await _fileLoads.putIfAbsent(
      path,
      () => fetchGeoJsonLayer(path),
    );
    if (!result.ok) _fileLoads.remove(path);
    return result;
  }

  /// Builds a vector PMTiles layer (mobile only; a no-op on web).
  Future<void> _buildVector(MapLayerConfig layer) async {
    if (!vectorLayersSupported) return;
    if (_vectorLayers.containsKey(layer.id) ||
        _vectorBuilding.contains(layer.id)) {
      return;
    }
    _vectorBuilding.add(layer.id);
    final token = ApiHeaders.token;
    final headers = {
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
    final widget = await buildVectorTileLayer(
      layer,
      ApiEnv.url(layer.path),
      headers,
    );
    if (!mounted) return;
    _vectorBuilding.remove(layer.id);
    if (widget != null) setState(() => _vectorLayers[layer.id] = widget);
  }

  Future<void> _loadLayer(MapLayerConfig layer) async {
    if (_layerPoints.containsKey(layer.id) || _loading.contains(layer.id)) {
      return;
    }
    _loading.add(layer.id);
    final result = await _loadFile(layer.path);
    if (!mounted) return;
    _loading.remove(layer.id);
    if (!result.ok) return; // leave the base map; just show no points
    // A station-type layer keeps only its own kind of station.
    final points = [
      for (final p in parseGeoPoints(result.data))
        if (layer.keepsPoint(p.props)) p,
    ];
    setState(() => _layerPoints[layer.id] = points);
    _maybeFitToData(points);
  }

  /// Opens the map on the first layer's points (once).
  void _maybeFitToData(List<GeoPoint> points) {
    // When the config gives a start area (the basin), stay on it.
    if (activeConfig.mapStartBounds != null) return;
    if (_fittedToData) return;
    final latLngs = [
      for (final p in points)
        if (p.lat != 0 || p.lng != 0) LatLng(p.lat, p.lng),
    ];
    if (latLngs.isEmpty) return;
    _fittedToData = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(latLngs),
            padding: const EdgeInsets.all(40),
          ),
        );
      } catch (_) {
        // Map not ready yet; ignore.
      }
    });
  }

  /// Opens the right data screen when a point marker is tapped.
  // ---------------------------------------------------------------------------
  // Tapped markers (the point card)
  // ---------------------------------------------------------------------------

  /// A marker was tapped: open its card, or a list when several markers
  /// sit on the same spot. While a drawing tool is open the tap adds a point.
  void _onPointTap(MapLayerConfig layer, GeoPoint p) {
    if (_tool != null) {
      _addToolPoint(LatLng(p.lat, p.lng));
      return;
    }
    final nearby = _markersNear(LatLng(p.lat, p.lng));
    if (nearby.length > 1) {
      setState(() {
        _nearby = nearby;
        _picked = null;
        _tapPoint = null;
      });
      return;
    }
    _openPoint(MapPointChoice(layer, p));
  }

  /// Every shown marker within a finger's width of [spot] on the screen.
  List<MapPointChoice> _markersNear(LatLng spot) {
    const fingerPixels = 22.0;
    final camera = _mapController.camera;
    final centre = camera.latLngToScreenOffset(spot);
    final found = <MapPointChoice>[];
    for (final layer in activeConfig.mapLayers) {
      if (layer.kind != MapLayerKind.point) continue;
      if (!(_enabled[layer.id] ?? false)) continue;
      for (final point in _layerPoints[layer.id] ?? const <GeoPoint>[]) {
        final offset = camera.latLngToScreenOffset(
          LatLng(point.lat, point.lng),
        );
        if ((offset - centre).distance <= fingerPixels) {
          found.add(MapPointChoice(layer, point));
        }
      }
    }
    return found;
  }

  void _openPoint(MapPointChoice choice) {
    // A catchment forecast point opens the rainfall card of its catchment.
    if (choice.layer.opensRainfall) {
      _openCatchment(choice.layer, choice.point);
      return;
    }
    setState(() {
      _picked = choice;
      _nearby = const [];
      _tapPoint =
          null; // the point card and the forecast table share the bottom
      _rainArea = null;
    });
  }

  void _closePoint() {
    setState(() {
      _picked = null;
      _nearby = const [];
    });
  }

  bool get _pointCardOpen => _picked != null || _nearby.isNotEmpty;

  // ---------------------------------------------------------------------------
  // Rainfall forecast of a basin or a catchment (Rain & stations tab)
  // ---------------------------------------------------------------------------

  /// Opens the rainfall card of the catchment that drains to [point].
  Future<void> _openCatchment(MapLayerConfig layer, GeoPoint point) async {
    final area = await findCatchmentOfPoint(layer, point);
    if (!mounted || area == null) return;
    _openRainArea(area);
  }

  void _openRainArea(RainArea area) {
    setState(() {
      _rainArea = area;
      _picked = null;
      _nearby = const [];
      _tapPoint = null; // the cards share the bottom of the map
    });
  }

  void _closeRainArea() => setState(() => _rainArea = null);

  /// The basin under [spot] in a shown "tap for rainfall" area layer, with
  /// all its parts (a basin can be split in several pieces). Null = none.
  RainArea? _basinAt(LatLng spot) {
    for (final layer in activeConfig.mapLayers) {
      if (!layer.opensRainfall || layer.kind != MapLayerKind.polygon) continue;
      if (!(_enabled[layer.id] ?? false)) continue;
      final shapes = _layerShapes[layer.id] ?? const <GeoShape>[];
      for (final shape in shapes) {
        if (!shapeContains(shape, spot)) continue;
        final name = activeConfig.rain.basinName.replaceAll(
          '{name}',
          shape.name,
        );
        return RainArea(
          name: name,
          parts: [
            for (final s in shapes)
              if (s.name == shape.name) s,
          ],
        );
      }
    }
    return null;
  }

  /// Opens the forecast page of a forecast point.
  void _openForecastPage(GeoPoint p) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ForecastStationDetailScreen(
          stationName: p.name,
          lat: p.lat,
          lng: p.lng,
          props: p.props,
        ),
      ),
    );
  }

  /// Opens the RTDAS data page of the station that measures a point.
  void _openStationPage(GeoPoint p, LiveReadingLink link) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RtdasDetailScreen(
          stationId: link.level.id,
          stationName: p.name,
          stationType: link.level.type,
          project: '${p.props['project_name'] ?? ''}',
          lat: p.lat,
          lng: p.lng,
        ),
      ),
    );
  }

  void _onLayerChanged(String id, bool value) {
    setState(() => _enabled[id] = value);
    if (value) {
      final layer = activeConfig.mapLayers.firstWhere((l) => l.id == id);
      _startLayer(layer);
    }
  }

  // ---------------------------------------------------------------------------
  // Weather
  // ---------------------------------------------------------------------------

  /// Anchor the slider range to the model's latest available step.
  Future<void> _loadLatestWeatherTime() async {
    final latest = await fetchLatestWeatherTime();
    if (!mounted || latest == null) return;
    setState(() {
      _maxTime = latest;
      _minTime = latest.subtract(_sliderSpan);
      if (_weatherTime.isAfter(_maxTime)) _weatherTime = _maxTime;
      if (_weatherTime.isBefore(_minTime)) _weatherTime = _minTime;
    });
  }

  void _toggleRainfall() {
    setState(() {
      _rainfallOn = !_rainfallOn;
      if (!_rainfallOn) {
        _stopPlay();
        _tapPoint = null;
      }
    });
  }

  void _setWeatherTime(DateTime time) => setState(() => _weatherTime = time);

  void _togglePlay() {
    if (_playing) {
      _stopPlay();
    } else {
      setState(() => _playing = true);
      _playTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
        if (!mounted) return;
        setState(() {
          var next = _weatherTime.add(WeatherTimeSlider.step);
          if (next.isAfter(_maxTime)) next = _minTime;
          _weatherTime = next;
        });
      });
    }
  }

  void _stopPlay() {
    _playTimer?.cancel();
    _playTimer = null;
    if (_playing) setState(() => _playing = false);
  }

  Future<void> _onMapTap(LatLng point) async {
    if (_tool != null) {
      _addToolPoint(point);
      return;
    }
    // A tap on the empty map first closes an open point card.
    if (_pointCardOpen) {
      _closePoint();
      return;
    }
    // A tap on a basin opens its rainfall; elsewhere it closes the card.
    final basin = _basinAt(point);
    if (basin != null) {
      _openRainArea(basin);
      return;
    }
    if (_rainArea != null) {
      _closeRainArea();
      return;
    }
    if (!_rainfallOn) return;
    setState(() {
      _tapPoint = point;
      _tapForecast = const [];
      _tapLoading = true;
      _tapFailed = false;
    });
    final result = await fetchPointForecast(
      point.latitude,
      point.longitude,
      anchor: _maxTime,
      back: _sliderSpan,
      forward: const Duration(hours: 3),
    );
    if (!mounted) return;
    setState(() {
      _tapLoading = false;
      if (result.ok) {
        _tapForecast = parsePointForecast(result.data);
        _tapFailed = _tapForecast.isEmpty;
      } else {
        _tapFailed = true;
      }
    });
  }

  void _closeForecast() => setState(() => _tapPoint = null);

  // ---------------------------------------------------------------------------
  // Drawing tools (Measure distance / Ground profile)
  // ---------------------------------------------------------------------------

  /// Opens a tool, or closes it when it is already open.
  void _toggleTool(MapTool tool) {
    if (_tool == tool) {
      _closeTool();
      return;
    }
    setState(() {
      _tool = tool;
      _tapPoint = null; // the forecast table and the tool share the bottom
      _picked = null;
      _nearby = const [];
      _rainArea = null;
      _toolPoints = [];
      _clearProfile();
    });
  }

  void _closeTool() {
    setState(() {
      _tool = null;
      _toolPoints = [];
      _clearProfile();
    });
  }

  void _addToolPoint(LatLng point) {
    setState(() {
      _toolPoints = [..._toolPoints, point];
      _clearProfile(); // the line changed, so an old profile is wrong now
    });
  }

  void _undoToolPoint() {
    if (_toolPoints.isEmpty) return;
    setState(() {
      _toolPoints = _toolPoints.sublist(0, _toolPoints.length - 1);
      _clearProfile();
    });
  }

  void _clearToolPoints() {
    setState(() {
      _toolPoints = [];
      _clearProfile();
    });
  }

  /// Forgets the profile (call inside setState).
  void _clearProfile() {
    _profileRequest++;
    _profile = null;
    _profileLoading = false;
    _profileFailed = false;
  }

  /// Reads the ground along the drawn line from the backend.
  Future<void> _loadProfile() async {
    final request = ++_profileRequest;
    setState(() {
      _profileLoading = true;
      _profileFailed = false;
    });
    final profile = await fetchTerrainProfile(_toolPoints);
    if (!mounted || request != _profileRequest) return;
    setState(() {
      _profileLoading = false;
      _profile = profile;
      _profileFailed = profile == null;
    });
  }

  // ---------------------------------------------------------------------------
  // Map controls
  // ---------------------------------------------------------------------------

  void _openLayers() => setState(() => _showLayers = true);
  void _closeLayers() => setState(() => _showLayers = false);

  void _zoomBy(double delta) {
    final camera = _mapController.camera;
    _mapController.move(camera.center, camera.zoom + delta);
  }

  void _recenter(AppConfig config) {
    final fit = _startFit(config);
    if (fit != null) {
      _mapController.fitCamera(fit);
      return;
    }
    _mapController.move(
      LatLng(config.mapCenterLat, config.mapCenterLng),
      config.mapInitialZoom,
    );
  }

  /// How to frame the config's start area (null when it has none).
  CameraFit? _startFit(AppConfig config) {
    final b = config.mapStartBounds;
    if (b == null) return null;
    return CameraFit.bounds(
      bounds: LatLngBounds(LatLng(b.south, b.west), LatLng(b.north, b.east)),
      padding: const EdgeInsets.all(24),
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  /// True when the phone's Back button should close something on the map
  /// (the Layers panel or the point forecast) instead of leaving the app.
  /// Only while the Map tab is on screen: the other tabs keep this screen
  /// alive in the background, and Back there must work as normal.
  bool _backClosesPanel(BuildContext context) {
    final mapTabVisible = TickerMode.valuesOf(context).enabled;
    return mapTabVisible &&
        (_showLayers ||
            _tapPoint != null ||
            _tool != null ||
            _pointCardOpen ||
            _rainArea != null);
  }

  /// Back closes the Layers panel first, then a drawing tool, then a point
  /// card, then the point forecast.
  void _onBackPressed(bool didPop, Object? result) {
    if (didPop) return;
    if (_showLayers) {
      _closeLayers();
    } else if (_tool != null) {
      _closeTool();
    } else if (_pointCardOpen) {
      _closePoint();
    } else if (_rainArea != null) {
      _closeRainArea();
    } else if (_tapPoint != null) {
      _closeForecast();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_backClosesPanel(context),
      onPopInvokedWithResult: _onBackPressed,
      child: _screen(),
    );
  }

  Widget _screen() {
    final config = activeConfig;
    return Column(
      children: [
        const AppScreenHeader(),
        Expanded(
          child: Stack(
            children: [
              // A navy strip behind the map's rounded top corners, so the map
              // looks like it rises out of the navbar.
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: _mapCorner,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.brandNavyDeep,
                        AppColors.brandNavy,
                        AppColors.brandNavyLift,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(_mapCorner),
                  ),
                  child: Stack(
                    children: [
                      _map(config),
                      _topTools(config),
                      _drawingTools(config),
                      if (_rainfallOn && !_bottomInUse) _tapHint(config),
                      if (!_bottomInUse) _mapLegend(),
                      if (!_bottomInUse) _basemapSelector(config),
                      _attribution(),
                      if (_tapPoint != null) _forecastTable(config),
                      if (_rainfallOn &&
                          _tool == null &&
                          !_pointCardOpen &&
                          _rainArea == null)
                        _timeSliderBar(config),
                      if (_tool != null) _toolPanel(config),
                      if (_pointCardOpen) _pointCard(config),
                      if (_rainArea != null) _rainCard(config),
                      if (_showLayers) _layersOverlay(config),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// True when a card (forecast table, drawing tool, point card) fills the
  /// bottom of the map, so the legend and basemap picker step aside.
  bool get _bottomInUse =>
      _tapPoint != null || _tool != null || _pointCardOpen || _rainArea != null;

  /// The rainfall forecast card of the tapped basin or catchment.
  Widget _rainCard(AppConfig config) {
    final area = _rainArea!;
    return Positioned(
      left: AppSpacing.md,
      right: AppSpacing.md,
      bottom: AppSpacing.lg,
      child: AreaRainfallCard(
        // A new key per area, so the card reads that area's forecast.
        key: ObjectKey(area),
        area: area,
        texts: config.rain,
        onClose: _closeRainArea,
      ),
    );
  }

  /// The card of a tapped marker, or the list of markers at one spot.
  Widget _pointCard(AppConfig config) {
    final picked = _picked;
    final Widget card;
    if (picked == null) {
      card = MapPointChooser(
        choices: _nearby,
        texts: config.pointPopup,
        onPick: _openPoint,
        onClose: _closePoint,
      );
    } else {
      final isForecast = picked.layer.id.toLowerCase().contains('forecast');
      card = MapPointPopup(
        // A new key per point, so the card reads that point's live values.
        key: ObjectKey(picked.point),
        layer: picked.layer,
        point: picked.point,
        texts: config.pointPopup,
        onClose: _closePoint,
        onOpenForecast: isForecast
            ? () => _openForecastPage(picked.point)
            : null,
        onOpenStation: (link) => _openStationPage(picked.point, link),
      );
    }
    return Positioned(
      left: AppSpacing.md,
      right: AppSpacing.md,
      bottom: AppSpacing.lg,
      child: card,
    );
  }

  /// How round the map's top corners are.
  static const double _mapCorner = 26;

  Widget _map(AppConfig config) {
    final pointLayers = [
      for (final layer in config.mapLayers)
        if (layer.kind == MapLayerKind.point && (_enabled[layer.id] ?? false))
          layer,
    ];
    return Positioned.fill(
      child: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: LatLng(config.mapCenterLat, config.mapCenterLng),
          initialZoom: config.mapInitialZoom,
          initialCameraFit: _startFit(config),
          minZoom: 4,
          maxZoom: 18,
          onTap: (_, point) => _onMapTap(point),
        ),
        children: [
          TileLayer(
            key: ValueKey(_basemapIndex),
            urlTemplate: config.basemaps[_basemapIndex].urlTemplate,
            subdomains: config.basemaps[_basemapIndex].subdomains,
            maxNativeZoom: config.basemaps[_basemapIndex].maxNativeZoom,
            userAgentPackageName: 'com.fams.dss_app',
          ),
          // Optional basemap overlay (Hybrid = imagery + place/boundary labels).
          if (config.basemaps[_basemapIndex].overlayUrlTemplate != null)
            TileLayer(
              key: ValueKey('overlay-$_basemapIndex'),
              urlTemplate: config.basemaps[_basemapIndex].overlayUrlTemplate!,
              maxNativeZoom: config.basemaps[_basemapIndex].maxNativeZoom,
              userAgentPackageName: 'com.fams.dss_app',
            ),
          // Rainfall forecast overlay, served by the backend proxy.
          if (_rainfallOn)
            Opacity(
              opacity: config.weather.tileOpacity,
              child: TileLayer(
                key: ValueKey('rain-${_weatherTime.toIso8601String()}'),
                urlTemplate: rainfallTileUrlTemplate(_weatherTime),
                tileProvider: NetworkTileProvider(
                  headers: rainfallTileHeaders(),
                ),
                minNativeZoom: config.weather.minZoom,
                maxNativeZoom: config.weather.maxZoom,
                userAgentPackageName: 'com.fams.dss_app',
              ),
            ),
          // Raster image layers (elevation, slope, land cover, ...).
          for (final layer in config.mapLayers)
            if (layer.kind == MapLayerKind.rasterTile &&
                (_enabled[layer.id] ?? false))
              _withOpacity(
                layer,
                RasterOverlayLayer(key: ValueKey(layer.id), layer: layer),
              ),
          // The flood library picture for the chosen discharge. The key is
          // its address, so a new discharge loads new tiles.
          if (_floodLibraryLayer(config) case final flood?)
            RasterOverlayLayer(key: ValueKey(flood.path), layer: flood),
          // Vector PMTiles layers (river / basin / boundaries), mobile only.
          for (final layer in config.mapLayers)
            if (layer.kind == MapLayerKind.vectorTile &&
                (_enabled[layer.id] ?? false) &&
                _vectorLayers[layer.id] != null)
              // The key keeps each layer's own state when others are added.
              KeyedSubtree(
                key: ValueKey('vector-${layer.id}'),
                child: _withOpacity(layer, _vectorLayers[layer.id]!),
              ),
          // Area layers (catchments, soil, ...).
          for (final layer in config.mapLayers)
            if (layer.kind == MapLayerKind.polygon &&
                (_enabled[layer.id] ?? false) &&
                _layerShapes[layer.id] != null)
              _withOpacity(
                layer,
                GeoPolygonLayer(
                  key: ValueKey(layer.id),
                  layer: layer,
                  shapes: _layerShapes[layer.id]!,
                ),
              ),
          // The outline of the area whose rainfall card is open.
          if (_rainArea != null) _rainAreaOutline(_rainArea!),
          // Config-driven point layers (RTDAS, forecasting stations, ...).
          for (final layer in pointLayers)
            _withOpacity(
              layer,
              MarkerLayer(
                markers: [
                  for (final p in _orderedPoints(layer))
                    Marker(
                      point: LatLng(p.lat, p.lng),
                      width: 34,
                      height: 34,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _onPointTap(layer, p),
                        child: Center(child: _pointMarker(layer, p)),
                      ),
                    ),
                ],
              ),
            ),
          // Name labels for layers that ask for them (drawn above markers).
          for (final layer in pointLayers)
            if (_showsLabels(layer))
              MapPointLabels(points: _layerPoints[layer.id] ?? const []),
          // The line drawn with the Measure / Ground profile tools.
          if (_tool != null) MapDrawnLine(points: _toolPoints),
          // An orange ring around the marker whose card is open.
          if (_picked != null) _selectionRing(_picked!.point),
        ],
      ),
    );
  }

  Widget _rainAreaOutline(RainArea area) {
    return IgnorePointer(
      child: PolygonLayer(
        polygons: [
          for (final part in area.parts)
            Polygon(
              points: part.outline,
              holePointsList: part.holes,
              color: AppColors.warning.withValues(alpha: 0.12),
              borderColor: AppColors.warning,
              borderStrokeWidth: 3,
            ),
        ],
      ),
    );
  }

  Widget _selectionRing(GeoPoint p) {
    return MarkerLayer(
      markers: [
        Marker(
          point: LatLng(p.lat, p.lng),
          width: 46,
          height: 46,
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.warning, width: 3),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The marker drawn for one point: a favourite star, a dam / gauge badge,
  /// or a plain coloured dot, depending on the layer's config.
  Widget _pointMarker(MapLayerConfig layer, GeoPoint p) {
    if (_isFavourite(layer, p)) return _favDot();
    if (layer.markerStyle == PointMarkerStyle.stationBadge) {
      return StationBadge(kind: stationKindOf(p.name));
    }
    if (layer.markerIcon case final icon?) return _iconDot(layer.color, icon);
    return SizedBox(width: 14, height: 14, child: _dot(layer.color));
  }

  /// True if this point is a favourite station (only RTDAS points can be).
  bool _isFavourite(MapLayerConfig layer, GeoPoint p) {
    if (!layer.id.toLowerCase().contains('rtdas')) return false;
    return p.stationId.isNotEmpty &&
        FavouritesStore.instance.isFavourite(p.stationId);
  }

  /// Points for a layer, with favourites last so they draw on top.
  List<GeoPoint> _orderedPoints(MapLayerConfig layer) {
    final points = _layerPoints[layer.id] ?? const <GeoPoint>[];
    if (!layer.id.toLowerCase().contains('rtdas')) return points;
    final normal = <GeoPoint>[];
    final favs = <GeoPoint>[];
    for (final p in points) {
      (_isFavourite(layer, p) ? favs : normal).add(p);
    }
    return [...normal, ...favs];
  }

  /// A highlighted marker for a favourite station (amber star).
  Widget _favDot() {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: AppColors.warning,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: const Icon(Icons.star, size: 16, color: Colors.white),
    );
  }

  /// A round marker in the layer colour with a small white icon inside.
  Widget _iconDot(Color color, IconData icon) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Icon(icon, size: 13, color: Colors.white),
    );
  }

  /// A small, lightweight station dot (kept simple so hundreds stay smooth).
  Widget _dot(Color color) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
      ),
    );
  }

  Widget _topTools(AppConfig config) {
    return Positioned(
      top: AppSpacing.md,
      right: AppSpacing.md,
      child: Column(
        children: [
          _toolButton(Icons.layers_outlined, _openLayers),
          const SizedBox(height: AppSpacing.sm),
          _toolButton(
            Icons.cloud_outlined,
            _toggleRainfall,
            active: _rainfallOn,
          ),
          const SizedBox(height: AppSpacing.sm),
          _toolButton(Icons.add, () => _zoomBy(1)),
          const SizedBox(height: AppSpacing.sm),
          _toolButton(Icons.remove, () => _zoomBy(-1)),
          const SizedBox(height: AppSpacing.sm),
          _toolButton(Icons.my_location, () => _recenter(config)),
        ],
      ),
    );
  }

  /// The north arrow and the two drawing tools, top-left like the portal.
  Widget _drawingTools(AppConfig config) {
    final texts = config.mapTools;
    return Positioned(
      top: AppSpacing.md,
      left: AppSpacing.md,
      child: Column(
        children: [
          MapCompass(controller: _mapController, tooltip: texts.northUp),
          const SizedBox(height: AppSpacing.sm),
          _toolButton(
            Icons.straighten_rounded,
            () => _toggleTool(MapTool.measure),
            active: _tool == MapTool.measure,
            tooltip: texts.measureTitle,
          ),
          const SizedBox(height: AppSpacing.sm),
          _toolButton(
            Icons.area_chart_outlined,
            () => _toggleTool(MapTool.profile),
            active: _tool == MapTool.profile,
            tooltip: texts.profileTitle,
          ),
        ],
      ),
    );
  }

  /// The card at the bottom while a drawing tool is open.
  Widget _toolPanel(AppConfig config) {
    return Positioned(
      left: AppSpacing.md,
      right: AppSpacing.md,
      bottom: AppSpacing.lg,
      child: MapToolPanel(
        tool: _tool!,
        points: _toolPoints,
        texts: config.mapTools,
        onUndo: _undoToolPoint,
        onClear: _clearToolPoints,
        onClose: _closeTool,
        onShowProfile: _loadProfile,
        profile: _profile,
        profileLoading: _profileLoading,
        profileFailed: _profileFailed,
      ),
    );
  }

  Widget _toolButton(
    IconData icon,
    VoidCallback onTap, {
    bool active = false,
    String? tooltip,
  }) {
    final button = _plainToolButton(icon, onTap, active: active);
    if (tooltip == null) return button;
    return Tooltip(message: tooltip, child: button);
  }

  Widget _plainToolButton(
    IconData icon,
    VoidCallback onTap, {
    bool active = false,
  }) {
    return Material(
      color: active ? AppColors.primary : AppColors.surface,
      elevation: 2,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          height: 48,
          width: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: active ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Icon(
            icon,
            size: 20,
            color: active ? Colors.white : AppColors.primary,
          ),
        ),
      ),
    );
  }

  Widget _mapLegend() {
    final flood = _floodLibraryLayer(activeConfig);
    final enabled = [
      for (final l in activeConfig.mapLayers)
        if (_enabled[l.id] ?? false) l,
      ?flood,
    ];
    return Positioned(
      left: AppSpacing.md,
      bottom: _rainfallOn ? _sliderZone : AppSpacing.lg,
      child: MapLegend(
        enabledLayers: enabled,
        areaSwatches: {
          for (final layer in enabled)
            if (layer.classes.isNotEmpty)
              layer.id: [
                for (final c in layer.classes) LegendSwatch(c.label, c.color),
              ]
            else if (layer.palette.isNotEmpty)
              layer.id: _areaSwatches(layer),
        },
      ),
    );
  }

  /// Each area's name and colour for a palette layer, in ID order, with
  /// each name listed once (a river catchment can have several parts).
  List<LegendSwatch> _areaSwatches(MapLayerConfig layer) {
    final shapes = [...?_layerShapes[layer.id]];
    int idOf(GeoShape s) => int.tryParse('${s.props[layer.paletteField]}') ?? 0;
    shapes.sort((a, b) => idOf(a).compareTo(idOf(b)));
    final seen = <String>{};
    return [
      for (final s in shapes)
        if (s.name.isNotEmpty && seen.add(s.name))
          LegendSwatch(s.name, layer.areaColor(s.props)),
    ];
  }

  /// Small map-provider credit, kept visible at the bottom edge.
  Widget _attribution() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: IgnorePointer(
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            color: const Color(0x66FFFFFF),
            child: Text(
              activeConfig.basemaps[_basemapIndex].attribution,
              style: AppTextStyles.label.copyWith(
                fontSize: 9,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _basemapSelector(AppConfig config) {
    return Positioned(
      right: AppSpacing.md,
      bottom: _rainfallOn ? _sliderZone : AppSpacing.lg,
      child: BasemapSelector(
        basemaps: config.basemaps,
        selectedIndex: _basemapIndex,
        centerLat: config.mapCenterLat,
        centerLng: config.mapCenterLng,
        onSelected: (i) => setState(() => _basemapIndex = i),
      ),
    );
  }

  Widget _tapHint(AppConfig config) {
    return Positioned(
      top: AppSpacing.md,
      left: AppSpacing.md,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.touch_app, size: 16, color: Colors.white),
            const SizedBox(width: AppSpacing.sm),
            Text(
              config.weather.texts.tapHint,
              style: AppTextStyles.label.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  // Height reserved for the time slider bar at the bottom (plus its margin).
  static const double _sliderZone = 84;

  Widget _timeSliderBar(AppConfig config) {
    return Positioned(
      left: AppSpacing.md,
      right: AppSpacing.md,
      bottom: AppSpacing.md,
      child: WeatherTimeSlider(
        minTime: _minTime,
        maxTime: _maxTime,
        value: _weatherTime,
        onChanged: _setWeatherTime,
        isPlaying: _playing,
        onPlayToggle: _togglePlay,
      ),
    );
  }

  Widget _forecastTable(AppConfig config) {
    return Positioned(
      left: AppSpacing.md,
      right: AppSpacing.md,
      bottom: _sliderZone,
      child: WeatherForecastTable(
        point: _tapPoint!,
        forecast: _tapForecast,
        selectedTime: _weatherTime,
        loading: _tapLoading,
        failed: _tapFailed,
        texts: config.weather.texts,
        onClose: _closeForecast,
      ),
    );
  }

  Widget _layersOverlay(AppConfig config) {
    return Positioned.fill(
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: _closeLayers,
              child: const ColoredBox(color: Color(0x66000000)),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: MapLayersSheet(
              enabledLayers: _enabled,
              onLayerChanged: _onLayerChanged,
              opacities: _opacity,
              onOpacityChanged: _onOpacityChanged,
              labelsOn: _labelsOn,
              onLabelsChanged: _onLabelsChanged,
              onZoomTo: _zoomToLayer,
              onTurnOffAll: _turnOffAllLayers,
              onReset: _resetLayers,
              onClose: _closeLayers,
              tabPanels: {
                if (hasFloodLibrary) MapLayerTab.flood: _floodPanel(config),
                if (config.mapLayers.any((l) => l.tab == MapLayerTab.rain))
                  MapLayerTab.rain: RainMapSwitchCard(
                    texts: config.rain,
                    isOn: _rainfallOn,
                    onChanged: (_) => _toggleRainfall(),
                  ),
              },
              tab: _layersTab,
              onTabChanged: (tab) => setState(() => _layersTab = tab),
            ),
          ),
        ],
      ),
    );
  }
}
