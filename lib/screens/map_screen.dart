import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../config/active_config.dart';
import '../config/app_config.dart';
import '../core/favourites_store.dart';
import '../core/network/api_env.dart';
import '../core/network/api_headers.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text_styles.dart';
import '../models/geo_point.dart';
import '../models/geo_shape.dart';
import '../models/weather.dart';
import '../services/geojson_service.dart';
import '../services/vector_layer_support.dart';
import '../services/weather_service.dart';
import '../widgets/app_screen_header.dart';
import '../widgets/basemap_selector.dart';
import '../widgets/geo_polygon_layer.dart';
import '../widgets/map_layers_sheet.dart';
import '../widgets/map_legend.dart';
import '../widgets/raster_overlay_layer.dart';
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

  // Which layers are on (by layer id), and the points loaded for each
  // point-layer (loaded lazily the first time a layer is turned on).
  late Map<String, bool> _enabled;
  final Map<String, List<GeoPoint>> _layerPoints = {};
  final Set<String> _loading = {}; // point layer ids currently loading
  bool _fittedToData = false;

  // Built vector-tile layer widgets (river/basin/boundaries), mobile only.
  final Map<String, Widget> _vectorLayers = {};
  final Set<String> _vectorBuilding = {};

  // Area shapes for polygon layers (catchments, soil), loaded when turned on.
  final Map<String, List<GeoShape>> _layerShapes = {};

  // Weather (rainfall overlay + tap-for-forecast), all through the proxy.
  bool _rainfallOn = false;
  late DateTime _weatherTime; // the 3-hour forecast step we show
  late DateTime _minTime; // slider start
  late DateTime _maxTime; // slider end (newest step the model has)
  bool _playing = false; // auto-advancing the slider
  Timer? _playTimer;

  // How far back the slider (and the point table) reach from the latest step.
  static const Duration _sliderSpan = Duration(days: 6);

  // The forecast table for a tapped point on the map.
  LatLng? _tapPoint;
  List<WeatherPoint> _tapForecast = const [];
  bool _tapLoading = false;
  bool _tapFailed = false;

  @override
  void initState() {
    super.initState();
    // Start on the configured default basemap (Hybrid), not the first one.
    final idx = activeConfig.basemaps
        .indexWhere((b) => b.name == defaultBasemapName);
    _basemapIndex = idx < 0 ? 0 : idx;
    _resetLayers();
    _maxTime = nearest3HourForecastTime();
    _minTime = _maxTime.subtract(_sliderSpan);
    _weatherTime = _maxTime;
    _loadEnabledLayers();
    _loadLatestWeatherTime();
    FavouritesStore.instance.addListener(_onFavouritesChanged);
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
    });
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
    final result = await fetchGeoJsonLayer(layer.path);
    if (!mounted) return;
    _loading.remove(layer.id);
    if (!result.ok) return; // leave the base map; just show nothing
    setState(() => _layerShapes[layer.id] = parseGeoShapes(result.data));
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
    final widget =
        await buildVectorTileLayer(layer, ApiEnv.url(layer.path), headers);
    if (!mounted) return;
    _vectorBuilding.remove(layer.id);
    if (widget != null) setState(() => _vectorLayers[layer.id] = widget);
  }

  Future<void> _loadLayer(MapLayerConfig layer) async {
    if (_layerPoints.containsKey(layer.id) || _loading.contains(layer.id)) {
      return;
    }
    _loading.add(layer.id);
    final result = await fetchGeoJsonLayer(layer.path);
    if (!mounted) return;
    _loading.remove(layer.id);
    if (!result.ok) return; // leave the base map; just show no points
    final points = parseGeoPoints(result.data);
    setState(() => _layerPoints[layer.id] = points);
    _maybeFitToData(points);
  }

  /// Opens the map on the first layer's points (once).
  void _maybeFitToData(List<GeoPoint> points) {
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
  void _onPointTap(MapLayerConfig layer, GeoPoint p) {
    final id = layer.id.toLowerCase();
    if (id.contains('rtdas')) {
      if (p.stationId.isEmpty) {
        _toast('No station id for this point.');
        return;
      }
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => RtdasDetailScreen(
          stationId: p.stationId,
          stationName: p.name,
          stationType: p.stationType,
          project: '${p.props['project_name'] ?? ''}',
          lat: p.lat,
          lng: p.lng,
        ),
      ));
    } else if (id.contains('forecast')) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ForecastStationDetailScreen(
          stationName: p.name,
          lat: p.lat,
          lng: p.lng,
          props: p.props,
        ),
      ));
    } else {
      // Dams and other simple points: just show the name.
      _toast(p.name.isEmpty ? layer.title : p.name);
    }
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 2)));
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
  // Map controls
  // ---------------------------------------------------------------------------

  void _openLayers() => setState(() => _showLayers = true);
  void _closeLayers() => setState(() => _showLayers = false);

  void _zoomBy(double delta) {
    final camera = _mapController.camera;
    _mapController.move(camera.center, camera.zoom + delta);
  }

  void _recenter(AppConfig config) {
    _mapController.move(
      LatLng(config.mapCenterLat, config.mapCenterLng),
      config.mapInitialZoom,
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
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
                      top: Radius.circular(_mapCorner)),
                  child: Stack(
                    children: [
                      _map(config),
                      _topTools(config),
                      if (_rainfallOn && _tapPoint == null) _tapHint(config),
                      if (_tapPoint == null) _mapLegend(),
                      if (_tapPoint == null) _basemapSelector(config),
                      _attribution(),
                      if (_tapPoint != null) _forecastTable(config),
                      if (_rainfallOn) _timeSliderBar(config),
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
          minZoom: 4,
          maxZoom: 18,
          onTap: (_, point) => _onMapTap(point),
        ),
        children: [
          TileLayer(
            key: ValueKey(_basemapIndex),
            urlTemplate: config.basemaps[_basemapIndex].urlTemplate,
            userAgentPackageName: 'com.fams.dss_app',
          ),
          // Optional basemap overlay (Hybrid = imagery + place/boundary labels).
          if (config.basemaps[_basemapIndex].overlayUrlTemplate != null)
            TileLayer(
              key: ValueKey('overlay-$_basemapIndex'),
              urlTemplate: config.basemaps[_basemapIndex].overlayUrlTemplate!,
              userAgentPackageName: 'com.fams.dss_app',
            ),
          // Rainfall forecast overlay, served by the backend proxy.
          if (_rainfallOn)
            Opacity(
              opacity: config.weather.tileOpacity,
              child: TileLayer(
                key: ValueKey('rain-${_weatherTime.toIso8601String()}'),
                urlTemplate: rainfallTileUrlTemplate(_weatherTime),
                tileProvider: NetworkTileProvider(headers: rainfallTileHeaders()),
                minNativeZoom: config.weather.minZoom,
                maxNativeZoom: config.weather.maxZoom,
                userAgentPackageName: 'com.fams.dss_app',
              ),
            ),
          // Raster image layers (elevation, slope, land cover, ...).
          for (final layer in config.mapLayers)
            if (layer.kind == MapLayerKind.rasterTile &&
                (_enabled[layer.id] ?? false))
              RasterOverlayLayer(key: ValueKey(layer.id), layer: layer),
          // Vector PMTiles layers (river / basin / boundaries), mobile only.
          for (final layer in config.mapLayers)
            if (layer.kind == MapLayerKind.vectorTile &&
                (_enabled[layer.id] ?? false) &&
                _vectorLayers[layer.id] != null)
              _vectorLayers[layer.id]!,
          // Area layers (catchments, soil, ...).
          for (final layer in config.mapLayers)
            if (layer.kind == MapLayerKind.polygon &&
                (_enabled[layer.id] ?? false) &&
                _layerShapes[layer.id] != null)
              GeoPolygonLayer(
                key: ValueKey(layer.id),
                layer: layer,
                shapes: _layerShapes[layer.id]!,
              ),
          // Config-driven point layers (RTDAS, forecasting stations, ...).
          for (final layer in pointLayers)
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
                      child: Center(
                        child: _isFavourite(layer, p)
                            ? _favDot()
                            : SizedBox(
                                width: 14,
                                height: 14,
                                child: _dot(layer.color)),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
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
          BoxShadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: const Icon(Icons.star, size: 16, color: Colors.white),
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
          _toolButton(Icons.cloud_outlined, _toggleRainfall,
              active: _rainfallOn),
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

  Widget _toolButton(IconData icon, VoidCallback onTap, {bool active = false}) {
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
                color: active ? AppColors.primary : AppColors.border),
          ),
          child: Icon(icon,
              size: 20, color: active ? Colors.white : AppColors.primary),
        ),
      ),
    );
  }

  Widget _mapLegend() {
    final enabled = [
      for (final l in activeConfig.mapLayers)
        if (_enabled[l.id] ?? false) l,
    ];
    return Positioned(
      left: AppSpacing.md,
      bottom: _rainfallOn ? _sliderZone : AppSpacing.lg,
      child: MapLegend(enabledLayers: enabled),
    );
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
              basemapAttribution,
              style: AppTextStyles.label
                  .copyWith(fontSize: 9, color: AppColors.textSecondary),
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
              onReset: _resetLayers,
              onClose: _closeLayers,
            ),
          ),
        ],
      ),
    );
  }
}
