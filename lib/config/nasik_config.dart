import 'package:flutter/material.dart';

import 'app_config.dart';
import 'nasik_flood_layers.dart';
import 'nasik_rain_layers.dart';
import '../core/theme/app_colors.dart';

/// Configuration for the NASIK DSS app.
///
/// Same structure as Cocon — only the data and text change. Fill in the
/// real Nasik values as they are confirmed.
/// Maharashtra, for "zoom to layer" on the state-wide boundary layers.
const MapBounds _maharashtra = MapBounds(
  south: 15.6,
  west: 72.6,
  north: 22.1,
  east: 80.9,
);

const AppConfig nasikConfig = AppConfig(
  appName: 'Upper Godavari River Basin',
  agencyName: 'Nashik Irrigation Development Corporation',
  agencyDivision: 'Hydrology Project Division, Chhatrapati Sambhajinagar',
  loginHeadline:
      'Real Time Streamflow Forecasting and Reservoir Operation Decision '
      'Support System (RTSF & RO DSS)',
  loginSubtitle:
      'Authenticate to monitor real-time streamflow forecasts, reservoir '
      'operation recommendations, and high-resolution geospatial intelligence.',
  loginFeatures: [
    'Operational dashboards and alerts',
    'AI-assisted decision guidance',
    'Live reservoir and basin status',
    'Secure, role-based access',
  ],
  copyright: '© 2025-26 Maharashtra Godavari Valley Development Corporation',
  login: defaultLoginTexts,
  navItems: defaultNavItems,
  basemaps: defaultBasemaps,
  layersTexts: defaultLayersTexts,
  mapCenterLat: 20.0,
  mapCenterLng: 73.78,
  mapInitialZoom: 9,
  // Open the map on the Upper Godavari basin on the grey basemap, like the
  // web portal.
  mapStartBounds: MapBounds(
    south: 19.45,
    west: 73.3,
    north: 20.66,
    east: 74.36,
  ),
  defaultBasemap: 'Grey',
  dashboard: defaultDashboardTexts,
  regionalNetworkName: 'Godavari River Basin Network',
  more: defaultMoreTexts,
  alerts: defaultAlertsTexts,
  stations: defaultStationsTexts,
  weather: defaultWeatherConfig,
  // The live readings shown on the dam / gauge cards (same as the portal).
  liveReadingLinks: [
    LiveReadingLink(
      nameContains: 'gangapur',
      level: RtdasStationRef('73B5A1FC', 'AWLG-Dam'),
      gateStations: [
        RtdasStationRef('73B5AF2E', 'Gate'),
        RtdasStationRef('101C0002', 'Gate'),
      ],
      gates: 9,
    ),
    LiveReadingLink(
      nameContains: 'gautami',
      level: RtdasStationRef('73B57946', 'AWLG-Dam'),
      gateStations: [RtdasStationRef('73B58710', 'AWLG-ODS+Gate')],
      gates: 3,
    ),
    LiveReadingLink(
      nameContains: 'kashyapi',
      level: RtdasStationRef('73B56A30', 'AWLG-Dam'),
      gateStations: [RtdasStationRef('73B57794', 'AWLG-ODS+Gate')],
      gates: 3,
    ),
    LiveReadingLink(
      nameContains: 'alandi',
      level: RtdasStationRef('73B6060A', 'AWLG-Dam'),
    ),
    LiveReadingLink(
      nameContains: 'nashik gd',
      level: RtdasStationRef('112C0031', 'AWLG-River'),
    ),
  ],
  api: ApiConfig(
    // Nasik test backend (the demodomain portal). The old production backend
    // is https://nashik-godavari-dss-backend.famsds.com. A
    // --dart-define=API_BASE_URL overrides this for local development.
    baseUrl: 'https://demodomain-backend.famsds.com',
    endpoints: {
      'login': '/auth/login',
      'signup': '/auth/signup',
      'logout': '/auth/logout',
      'refresh': '/auth/refresh',
      'health': '/health/',
      'stationsRoster': '/rtdas-stations/',
      'stationTypes': '/rtdas-stations/types',
      // RTDAS real-time observations (latest reading + full history).
      'rtdasLatest': '/rtdas-stations/latest',
      'rtdasHistorical': '/rtdas-stations/historical',
      'stationForecast': '/station-forecast-data/',
      'forecastStations': '/geojson/DSS_Nashik_ForecastLocation_v02.geojson',
      // Weather, all through the backend proxy (never the weather service).
      'wmsRainfallTiles': '/wms/tiles/{provider}/{layer}/{z}/{x}/{y}.png',
      'wmsLatestTime': '/wms/latest-time',
      'wmsForecast': '/wms/forecast',
      // Ground elevation along a line (the Ground profile map tool).
      'terrainProfile': '/terrain/profile',
      'areaRainfall': '/wms/forecast/zonal-stats',
      // Flood maps: the flood extent library (discharge slider) and its
      // tiles. {mode} is 'depth' or 'wse', {q} the discharge in m³/s.
      'floodLibrary': '/flood/library',
      'floodTile': '/flood/tile/{mode}/{q}/{z}/{x}/{y}.png',
    },
  ),
  // The same layers, files and colours as the web portal (demodomain).
  mapLayers: [
    // --- Stations (GeoJSON points) ---
    MapLayerConfig(
      id: 'rtdas',
      title: 'RTDAS Stations',
      group: 'Stations',
      kind: MapLayerKind.point,
      path: '/rtdas-stations/',
      color: AppColors.markerNormal,
    ),
    MapLayerConfig(
      id: 'forecasting',
      title: 'Forecast Locations',
      group: 'Stations',
      kind: MapLayerKind.point,
      path: '/geojson/DSS_Nashik_ForecastLocation_v02.geojson',
      color: AppColors.warning,
      defaultEnabled: true,
      // Dam / river-gauge badges with name labels, like the portal.
      markerStyle: PointMarkerStyle.stationBadge,
      showLabels: true,
    ),
    MapLayerConfig(
      id: 'rain-gauge-imd',
      title: 'IMD Rain Gauges',
      group: 'Stations',
      kind: MapLayerKind.point,
      path: '/geojson/DSS_Nashik_Rainfall_IMD_Station_v01.geojson',
      color: Color(0xFFFF0400),
    ),
    MapLayerConfig(
      id: 'rain-gauge-cwc',
      title: 'CWC Rain Gauges',
      group: 'Stations',
      kind: MapLayerKind.point,
      path: '/geojson/DSS_Nashik_Rainfall_CWC_DesignRainfall.geojson',
      color: Color(0xFFFF22CF),
    ),
    MapLayerConfig(
      id: 'river-gauge-cwc',
      title: 'CWC River Gauges',
      group: 'Stations',
      kind: MapLayerKind.point,
      path: '/geojson/DSS_Nashik_RiverGauge_CWC_Station_v01.geojson',
      color: Color(0xFF6BCF00),
    ),
    MapLayerConfig(
      id: 'river-gauge-hp',
      title: 'Hydrology Project Division Gauges',
      group: 'Stations',
      kind: MapLayerKind.point,
      path: '/geojson/DSS_Nashik_RiverGauge_HP_Station_v01.geojson',
      color: Color(0xFF14B8A6),
    ),
    // --- Rivers & reservoirs (vector PMTiles; mobile only) ---
    MapLayerConfig(
      id: 'main-river',
      title: 'Main Rivers',
      group: 'Rivers & Reservoirs',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/River_Network.pmtiles',
      color: Color(0xFF0F4A94),
      strokeWidth: 2.8,
      defaultEnabled: true,
    ),
    MapLayerConfig(
      id: 'tributaries',
      title: 'Tributaries',
      group: 'Rivers & Reservoirs',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/Stream_order.pmtiles',
      color: Color(0xFF6FB0E4),
      strokeWidth: 1.5,
      defaultEnabled: true,
    ),
    MapLayerConfig(
      id: 'water-bodies',
      title: 'Reservoirs and Lakes',
      group: 'Rivers & Reservoirs',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/Water_bodies.pmtiles',
      color: Color(0xFF2F7FB8),
      strokeWidth: 1,
      defaultEnabled: true,
    ),
    // --- Dams & canals ---
    MapLayerConfig(
      id: 'major-dams',
      title: 'Major Dams (Large)',
      group: 'Dams & Canals',
      kind: MapLayerKind.point,
      path: '/geojson/NDSS_Dams_Large.geojson',
      color: Color(0xFFE65100),
    ),
    MapLayerConfig(
      id: 'minor-dams',
      title: 'Minor Dams (Medium)',
      group: 'Dams & Canals',
      kind: MapLayerKind.point,
      path: '/geojson/NDSS_Dams_Medium.geojson',
      color: Color(0xFFFFB300),
    ),
    MapLayerConfig(
      id: 'canals',
      title: 'Canals',
      group: 'Dams & Canals',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/Canal.pmtiles',
      color: Color(0xFF0E7490),
      strokeWidth: 1.8,
    ),
    // --- Basins ---
    MapLayerConfig(
      id: 'basin',
      title: 'Project Basin (Upper Godavari)',
      group: 'Basins',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/NDSS_Basin.pmtiles',
      color: Color(0xFF0F4C4A),
      strokeWidth: 2.5,
    ),
    MapLayerConfig(
      id: 'sub-basin',
      title: 'Sub-basins',
      group: 'Basins',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/NDSS_SubBasins_100.pmtiles',
      color: Color(0xFF475569),
      strokeWidth: 1.5,
    ),
    MapLayerConfig(
      id: 'catchments',
      title: 'Catchments of the Main Rivers',
      group: 'Basins',
      kind: MapLayerKind.polygon,
      path: '/geojson/DSS_Nashik_Catchment_Ids.geojson',
      color: Color(0xFF334155), // outline
      strokeWidth: 1.6,
      defaultEnabled: true,
      // One colour per river catchment (by its ID), same as the portal.
      fillOpacity: 0.42,
      palette: [
        Color(0xFF4E79A7),
        Color(0xFFF28E2B),
        Color(0xFF59A14F),
        Color(0xFFE15759),
        Color(0xFFB07AA1),
        Color(0xFF76B7B2),
        Color(0xFFEDC948),
      ],
      paletteField: 'ID',
    ),
    MapLayerConfig(
      id: 'india-basins',
      title: 'River Basins of India',
      group: 'Basins',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/Indian_basin.pmtiles',
      color: Color(0xFF00DFF8),
      strokeWidth: 2,
      bounds: MapBounds(south: 6.5, west: 68, north: 37.5, east: 97.5),
    ),
    // --- Boundaries (vector PMTiles; mobile only) ---
    MapLayerConfig(
      id: 'state-boundary',
      title: 'State Boundary',
      group: 'Boundaries',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/NDSS_MH_State_v.pmtiles',
      color: Color(0xFFBE123C),
      strokeWidth: 2.5,
      bounds: _maharashtra,
    ),
    MapLayerConfig(
      id: 'district-boundary',
      title: 'District Boundary',
      group: 'Boundaries',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/NDSS_MH_Districts_v.pmtiles',
      color: Color(0xFF7C3AED),
      strokeWidth: 1.8,
      bounds: _maharashtra,
    ),
    MapLayerConfig(
      id: 'tehsil-boundary',
      title: 'Tehsil Boundary',
      group: 'Boundaries',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/NDSS_MH_Tehsils_v.pmtiles',
      color: Color(0xFFB45309),
      strokeWidth: 1.4,
      bounds: _maharashtra,
    ),
    MapLayerConfig(
      id: 'village-boundary',
      title: 'Village Boundary',
      group: 'Boundaries',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/Nashik_Villages.pmtiles',
      color: Color(0xFFA8A29E),
      strokeWidth: 1,
    ),
    MapLayerConfig(
      id: 'india-boundary',
      title: 'India Boundary',
      group: 'Boundaries',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/India_simplified.pmtiles',
      // The app's brand blue (AppColors.brandBlue), outline only.
      color: Color(0xFF0E7FD6),
      strokeWidth: 1,
      defaultEnabled: true,
      alwaysOn: true,
      // Outline only: a filled India would grey out the whole map.
      fillArea: false,
    ),
    // --- Terrain, land cover and soil ---
    MapLayerConfig(
      id: 'dem-30m',
      title: 'Ground Elevation (30 m)',
      group: 'Terrain & Land',
      kind: MapLayerKind.rasterTile,
      path: '/tiff/NDSS_Elevation_30m_shaded_RGB_cog/{z}/{x}/{y}.png',
      color: Color(0xFF8D6E63),
      opacity: 0.8,
    ),
    MapLayerConfig(
      id: 'dem-survey',
      title: 'Survey Terrain (1 m)',
      group: 'Terrain & Land',
      kind: MapLayerKind.rasterTile,
      path: '/flood/terrain/{z}/{x}/{y}.webp',
      color: Color(0xFF006147),
      opacity: 0.8,
    ),
    MapLayerConfig(
      id: 'dem-30m-contours',
      title: 'Contours (30 m ground)',
      group: 'Terrain & Land',
      kind: MapLayerKind.rasterTile,
      path: '/flood/contours/dem30/{z}/{x}/{y}.png',
      color: Color(0xFF7A4E28),
    ),
    MapLayerConfig(
      id: 'dem-survey-contours',
      title: 'Contours (survey terrain)',
      group: 'Terrain & Land',
      kind: MapLayerKind.rasterTile,
      path: '/flood/contours/survey/{z}/{x}/{y}.png',
      color: Color(0xFF7A4E28),
    ),
    MapLayerConfig(
      id: 'slope',
      title: 'Slope (%)',
      group: 'Terrain & Land',
      kind: MapLayerKind.rasterTile,
      path: '/tiff/NDSS_Slope_30m_RGB_cog/{z}/{x}/{y}.png',
      color: Color(0xFFEF6C00),
      opacity: 0.8,
    ),
    MapLayerConfig(
      id: 'lulc',
      title: 'Land Use and Land Cover (10 m)',
      group: 'Terrain & Land',
      kind: MapLayerKind.rasterTile,
      path: '/tiff/NDSS_LandCover_10m_RGB_cog/{z}/{x}/{y}.png',
      color: Color(0xFF2E7D32),
      opacity: 0.8,
    ),
    MapLayerConfig(
      id: 'curve-number',
      title: 'Curve Number',
      group: 'Terrain & Land',
      kind: MapLayerKind.rasterTile,
      path: '/tiff/NDSS_CurveNumber_10m_RGB_cog/{z}/{x}/{y}.png',
      color: Color(0xFF6D28D9),
      opacity: 0.8,
    ),
    MapLayerConfig(
      id: 'soil',
      title: 'Soil Group',
      group: 'Terrain & Land',
      kind: MapLayerKind.polygon,
      path: '/geojson/NashikSoil.geojson',
      color: Color(0xFFFD8D3C),
      strokeWidth: 1,
    ),
    // --- Flood maps tab ---
    ...nasikFloodLayers,
    // --- Rain & stations tab ---
    ...nasikRainLayers,
  ],
  floodReturnPeriods: [
    ReturnPeriodConfig(
      id: 'rp20',
      title: '20-Year Period',
      description: 'Low intensity, high frequency',
      years: 20,
    ),
    ReturnPeriodConfig(
      id: 'rp50',
      title: '50-Year Period',
      description: 'Moderate regional risk level',
      years: 50,
    ),
    ReturnPeriodConfig(
      id: 'rp100',
      title: '100-Year Period',
      description: 'High intensity planning standard',
      years: 100,
    ),
    ReturnPeriodConfig(
      id: 'rp500',
      title: '500-Year Period',
      description: 'Extreme event visualization',
      years: 500,
    ),
  ],
  theme: ThemeConfig(primary: AppColors.primary, accent: AppColors.accent),
);
