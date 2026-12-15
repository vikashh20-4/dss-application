import 'package:flutter/material.dart';

import 'app_config.dart';
import '../core/theme/app_colors.dart';

/// Configuration for the COCON (Konkan) DSS app.
///
/// Change values here. Never hard-code these texts, endpoints or layers
/// inside screens.
const AppConfig coconConfig = AppConfig(
  appName: 'KIDC - Hydrology',
  agencyName: 'Konkan Irrigation Development Corporation (KIDC)',
  agencyDivision: 'Hydrology Project Division, Kalwa, Thane',
  loginHeadline:
      'Real Time Streamflow Forecasting & Reservoir Operation Decision '
      'Support System (RTSF & RO DSS) for West Flowing River Basins, '
      'Maharashtra State (Operational Flood Forecasting System)',
  loginSubtitle:
      'Authenticate to monitor real-time streamflow forecasts, reservoir '
      'operation recommendations, and high-resolution geospatial intelligence.',
  loginFeatures: [
    'Operational dashboards and alerts',
    'AI-assisted decision guidance',
    'Live reservoir and basin status',
    'Secure, role-based access',
  ],
  copyright: '© 2025-26 Maharashtra Konkan Valley Development Corporation',
  login: defaultLoginTexts,
  navItems: defaultNavItems,
  basemaps: defaultBasemaps,
  layersTexts: defaultLayersTexts,
  mapCenterLat: 17.0,
  mapCenterLng: 73.4,
  mapInitialZoom: 9,
  dashboard: defaultDashboardTexts,
  regionalNetworkName: 'Konkan River Basin Network',
  more: defaultMoreTexts,
  alerts: defaultAlertsTexts,
  stations: defaultStationsTexts,
  weather: defaultWeatherConfig,
  api: ApiConfig(
    // TODO: set the Konkan production backend URL here when available.
    // Until then this falls back to the local dev backend; a
    // --dart-define=API_BASE_URL overrides it.
    baseUrl: 'http://127.0.0.1:8000',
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
      'forecastStations': '/geojson/forecaststation.geojson',
      // Weather, all through the backend proxy (never the weather service).
      'wmsRainfallTiles': '/wms/tiles/{provider}/{layer}/{z}/{x}/{y}.png',
      'wmsLatestTime': '/wms/latest-time',
      'wmsForecast': '/wms/forecast',
      // Ground elevation along a line (the Ground profile map tool).
      'terrainProfile': '/terrain/profile',
    },
  ),
  mapLayers: [
    // --- Stations (GeoJSON points) ---
    MapLayerConfig(
      id: 'rtdas',
      title: 'RTDAS Stations',
      group: 'Stations',
      kind: MapLayerKind.point,
      path: '/rtdas-stations/',
      color: AppColors.markerNormal,
      defaultEnabled: true,
    ),
    MapLayerConfig(
      id: 'forecasting',
      title: 'Forecasting Stations',
      group: 'Stations',
      kind: MapLayerKind.point,
      path: '/geojson/forecaststation.geojson',
      color: AppColors.warning,
    ),
    // --- Rivers & drainage (vector PMTiles; mobile only) ---
    MapLayerConfig(
      id: 'main-river',
      title: 'Main River',
      group: 'Rivers & Drainage',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/Main_River.pmtiles',
      color: Color(0xFF0F3AFF),
      strokeWidth: 3,
    ),
    MapLayerConfig(
      id: 'tributaries',
      title: 'Tributaries',
      group: 'Rivers & Drainage',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/Konkan_Rivers.pmtiles',
      color: Color(0xFF005D93),
      strokeWidth: 1.5,
    ),
    MapLayerConfig(
      id: 'water-bodies',
      title: 'Water Bodies',
      group: 'Rivers & Drainage',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/Konkan_waterbodies.pmtiles',
      color: Color(0xFF00BCD4),
      strokeWidth: 1,
    ),
    // --- Water infrastructure (GeoJSON points; need login) ---
    MapLayerConfig(
      id: 'major-dams',
      title: 'Major Dams',
      group: 'Water Infrastructure',
      kind: MapLayerKind.point,
      path: '/geojson/Konkan_Dams.geojson',
      color: Color(0xFFB45309),
    ),
    MapLayerConfig(
      id: 'minor-dams',
      title: 'Minor Dams (Dam/Weir/Barrage)',
      group: 'Water Infrastructure',
      kind: MapLayerKind.point,
      path: '/geojson/Konkan_all_dam.geojson',
      color: Color(0xFFD97706),
    ),
    // --- Basins (vector PMTiles; mobile only) ---
    MapLayerConfig(
      id: 'basin',
      title: 'Konkan Basin',
      group: 'Basins',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/Konkan_Basin.pmtiles',
      color: Color(0xFF00897B),
      strokeWidth: 2.5,
    ),
    MapLayerConfig(
      id: 'sub-basin',
      title: 'Sub Basins',
      group: 'Basins',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/Konkan_SubBasin.pmtiles',
      color: Color(0xFF4E4A4A),
      strokeWidth: 2,
    ),
    MapLayerConfig(
      id: 'india-basins',
      title: 'India Basins',
      group: 'Basins',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/Indian_basin.pmtiles',
      color: Color(0xFF00DFF8),
      strokeWidth: 3,
    ),
    // --- Administrative boundaries (vector PMTiles; mobile only) ---
    MapLayerConfig(
      id: 'state-boundary',
      title: 'State Boundary',
      group: 'Administrative',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/Maharashtra_State_updated_latest.pmtiles',
      color: Color(0xFFD32F2F),
      strokeWidth: 3,
    ),
    MapLayerConfig(
      id: 'district-boundary',
      title: 'District Boundary',
      group: 'Administrative',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/Maharashtra_districts_updated_latest.pmtiles',
      color: Color(0xFFF57C00),
      strokeWidth: 1.8,
    ),
    MapLayerConfig(
      id: 'tehsil-boundary',
      title: 'Tehsil Boundary',
      group: 'Administrative',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/Maharashtra_Tehsil_updated.pmtiles',
      color: Color(0xFF7B1FA2),
      strokeWidth: 2.2,
    ),
    MapLayerConfig(
      id: 'village-boundary',
      title: 'Village Boundary',
      group: 'Administrative',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/Konkan_Villages.pmtiles',
      color: Color(0xFF00796B),
      strokeWidth: 1.8,
    ),
    MapLayerConfig(
      id: 'india-boundary',
      title: 'India Boundary',
      group: 'Administrative',
      kind: MapLayerKind.vectorTile,
      path: '/tiles/India_simplified.pmtiles',
      color: Color(0xFF656567),
      strokeWidth: 1,
      defaultEnabled: true,
      alwaysOn: true,
    ),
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
