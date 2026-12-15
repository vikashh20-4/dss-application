import 'package:flutter/material.dart';

import 'flood_config.dart';
import 'point_popup_config.dart';
import 'rain_config.dart';

export 'flood_config.dart';
export 'point_popup_config.dart';
export 'rain_config.dart';

/// The path for each API call. The base URL lives in env (see ApiEnv),
/// so only the endpoint paths are listed here.
class ApiConfig {
  /// The backend base URL for this app (scheme + host, no trailing slash).
  /// Each app points at its own backend, so this differs between Cocon and
  /// Nasik. A build-time --dart-define=API_BASE_URL still overrides it (handy
  /// for local development against 127.0.0.1).
  final String baseUrl;

  /// A name -> path map, e.g. 'login' -> '/auth/login'.
  final Map<String, String> endpoints;

  const ApiConfig({required this.baseUrl, required this.endpoints});

  /// Get the path for a name. Throws a clear error if the name is
  /// missing, so a typo is caught early instead of failing silently.
  String path(String name) {
    final value = endpoints[name];
    if (value == null) {
      throw ArgumentError('No API endpoint named "$name" in config.');
    }
    return value;
  }
}

/// What kind of data a map layer is, and how it is drawn.
enum MapLayerKind {
  point, // GeoJSON points -> map markers
  line, // GeoJSON lines -> polylines
  polygon, // GeoJSON polygons -> filled shapes
  vectorTile, // PMTiles vector tiles (rivers, basins, boundaries)
  rasterTile, // XYZ raster PNG tiles (DEM, LULC, ...)
}

/// How the points of a point layer are drawn on the map.
enum PointMarkerStyle {
  dot, // a small coloured dot in the layer colour
  stationBadge, // a dam or river-gauge badge, like the web portal
}

/// One toggleable map layer, fully described by config.
///
/// [path] is relative to the API prefix (e.g. '/rtdas-stations/',
/// '/geojson/forecaststation.geojson', '/tiles/Konkan_Basin.pmtiles'); the
/// network layer turns it into a full URL. Layers are grouped in the Layers
/// panel by [group].
class MapLayerConfig {
  final String id; // short code
  final String title; // text shown to the user
  final String group; // section heading in the Layers panel
  final MapLayerKind kind;
  final String path; // API path (relative to the prefix)
  final Color color; // line/marker color
  final double strokeWidth; // line width (lines / vector tiles)
  final double opacity; // 0..1
  final bool defaultEnabled; // on when the map opens?
  final bool alwaysOn; // always loaded; no on/off toggle shown to the user
  final bool fillArea; // shade the inside of areas (false = outline only)
  final PointMarkerStyle markerStyle; // how points are drawn (point layers)
  final bool showLabels; // write each point's name next to it on the map
  final double fillOpacity; // how strong the area shading is (0..1)
  final double vectorFillOpacity; // the same, for vector-tile areas

  /// Area layers only: give every area its own colour from this list, picked
  /// by the number in [paletteField] (1 = first colour, 2 = second, ...).
  /// Empty = every area uses [color]. The legend then lists each area's name.
  final List<Color> palette;
  final String paletteField;

  /// The area "zoom to layer" shows, for layers whose data the app cannot
  /// measure itself (vector / raster tiles). Points and areas loaded from
  /// GeoJSON are measured from their own data, so they can leave this empty.
  final MapBounds? bounds;

  /// Which tab of the Layers panel lists this layer.
  final MapLayerTab tab;

  /// Colour classes (hazard H1..H6, urban / rural, ...). For area layers each
  /// area takes the colour of the class whose value matches its
  /// [classField]; for raster layers the classes only fill the legend.
  final String classField;
  final List<AreaClass> classes;

  /// Point layers only: keep just the points whose [pointTypeField] is one of
  /// [pointTypes] (e.g. station_type 'ARS'). Empty = keep every point.
  final String pointTypeField;
  final List<String> pointTypes;

  /// Point layers only: a small white icon drawn inside the marker (rain
  /// drop, gate, ...). Null = a plain dot.
  final IconData? markerIcon;

  /// Tapping this layer opens the rainfall forecast card (Rain & stations).
  /// For an area layer the tapped area is used. For a point layer the area
  /// is looked up in [rainfallAreaPath]: the one whose [rainfallMatchField]
  /// equals the point's.
  final bool opensRainfall;
  final String rainfallAreaPath;
  final String rainfallMatchField;

  const MapLayerConfig({
    required this.id,
    required this.title,
    required this.group,
    required this.kind,
    required this.path,
    this.color = const Color(0xFF2563EB),
    this.strokeWidth = 2,
    this.opacity = 1,
    this.defaultEnabled = false,
    this.alwaysOn = false,
    this.fillArea = true,
    this.markerStyle = PointMarkerStyle.dot,
    this.showLabels = false,
    this.fillOpacity = 0.16,
    this.vectorFillOpacity = 0.12,
    this.palette = const [],
    this.paletteField = 'ID',
    this.bounds,
    this.tab = MapLayerTab.layers,
    this.classField = '',
    this.classes = const [],
    this.pointTypeField = '',
    this.pointTypes = const [],
    this.markerIcon,
    this.opensRainfall = false,
    this.rainfallAreaPath = '',
    this.rainfallMatchField = 'UID',
  });

  /// True if this point layer keeps a point with these [props].
  bool keepsPoint(Map<String, dynamic> props) {
    if (pointTypes.isEmpty) return true;
    return pointTypes.contains('${props[pointTypeField] ?? ''}'.trim());
  }

  /// The colour of one area, using [classes] or [palette] when the layer has
  /// them. [props] are the area's GeoJSON properties.
  Color areaColor(Map<String, dynamic> props) {
    if (classes.isNotEmpty) {
      final value = '${props[classField]}';
      for (final c in classes) {
        if (c.value == value) return c.color;
      }
      return color;
    }
    if (palette.isEmpty) return color;
    final number = int.tryParse('${props[paletteField]}') ?? 1;
    return palette[(number - 1) % palette.length];
  }
}

/// One flood "return period" option (e.g. 50-Year Period).
class ReturnPeriodConfig {
  final String id;
  final String title; // "50-Year Period"
  final String description; // "Moderate regional risk level"
  final int years;

  const ReturnPeriodConfig({
    required this.id,
    required this.title,
    required this.description,
    required this.years,
  });
}

/// Brand colors. The same for both apps by default, but kept here so an
/// app CAN look different later if it is ever needed.
class ThemeConfig {
  final Color primary;
  final Color accent;

  const ThemeConfig({required this.primary, required this.accent});
}

/// Generic UI labels for the login screen.
///
/// These are the same for both apps (the UI is identical), so both use the
/// shared [defaultLoginTexts]. App-specific login text (the headline,
/// subtitle, feature list and copyright) lives on [AppConfig] instead.
class LoginTexts {
  final String secureAccessLabel; // "SECURE ACCESS" pill
  final String badgeText; // "RTSF & RO DSS" status pill
  final String signInTitle; // "Sign In"
  final String signInSubtitle; // "Access the Flood Intelligence System"
  final String emailLabel; // "EMAIL"
  final String emailHint; // "Enter your email"
  final String passwordLabel; // "PASSWORD"
  final String passwordHint; // "Enter your password"
  final String showLabel; // "Show"
  final String hideLabel; // "Hide"
  final String signInButton; // "Sign In"
  final String developedForPrefix; // "Developed for"
  final String poweredBy; // small footer credit

  const LoginTexts({
    required this.secureAccessLabel,
    required this.badgeText,
    required this.signInTitle,
    required this.signInSubtitle,
    required this.emailLabel,
    required this.emailHint,
    required this.passwordLabel,
    required this.passwordHint,
    required this.showLabel,
    required this.hideLabel,
    required this.signInButton,
    required this.developedForPrefix,
    required this.poweredBy,
  });
}

/// The default login labels, shared by both apps.
const LoginTexts defaultLoginTexts = LoginTexts(
  secureAccessLabel: 'SECURE ACCESS',
  badgeText: 'RTSF & RO DSS',
  signInTitle: 'Sign In',
  signInSubtitle: 'Access the Flood Intelligence System',
  emailLabel: 'EMAIL',
  emailHint: 'Enter your email',
  passwordLabel: 'PASSWORD',
  passwordHint: 'Enter your password',
  showLabel: 'Show',
  hideLabel: 'Hide',
  signInButton: 'Sign In',
  developedForPrefix: 'Developed for',
  poweredBy: 'Powered by FAMS®',
);

/// One item in the bottom navigation bar.
class NavItemConfig {
  final String id;
  final String label;
  final IconData icon;

  const NavItemConfig({
    required this.id,
    required this.label,
    required this.icon,
  });
}

/// The bottom navigation tabs (same for both apps).
const List<NavItemConfig> defaultNavItems = [
  NavItemConfig(id: 'home', label: 'Home', icon: Icons.home_outlined),
  NavItemConfig(
    id: 'alerts',
    label: 'Alerts',
    icon: Icons.warning_amber_rounded,
  ),
  NavItemConfig(id: 'map', label: 'Map', icon: Icons.map_outlined),
  NavItemConfig(
    id: 'stations',
    label: 'Stations',
    icon: Icons.bar_chart_rounded,
  ),
  NavItemConfig(id: 'more', label: 'More', icon: Icons.menu),
];

/// One base-map choice: a name, the tile-server URL template, and an optional
/// overlay drawn on top (used by "Hybrid" to add place labels over imagery).
class BasemapConfig {
  final String name;
  final String urlTemplate; // uses {z}/{x}/{y}
  final String? overlayUrlTemplate; // optional labels/boundaries overlay
  final List<String> subdomains; // fills {s} in the URL (e.g. a, b, c)
  final int maxNativeZoom; // deepest zoom the tile server has; past it, zoom in on those tiles
  final String attribution; // credit line shown on the map

  const BasemapConfig({
    required this.name,
    required this.urlTemplate,
    this.overlayUrlTemplate,
    this.subdomains = const [],
    this.maxNativeZoom = 19,
    this.attribution = basemapAttribution,
  });
}

/// The base-map options shown on the map (same for both apps), in the same
/// order as the web portal: Grey, Street, Satellite, Terrain, Topography.
///
/// Most come from Esri ArcGIS Online (free, no API key, and allowed for app
/// use — unlike the public OpenStreetMap tiles, which block apps, so "Street"
/// uses Esri's street map). Topography comes from OpenTopoMap. Each one's
/// credit is shown on the map.
const List<BasemapConfig> defaultBasemaps = [
  // A calm light-grey map (like the web portal), with place names on top, so
  // the coloured data layers stand out.
  BasemapConfig(
    name: 'Grey',
    urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Light_Gray_Base/MapServer/tile/{z}/{y}/{x}',
    overlayUrlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Light_Gray_Reference/MapServer/tile/{z}/{y}/{x}',
    maxNativeZoom: 16, // Esri's grey map has no tiles past zoom 16
  ),
  BasemapConfig(
    name: 'Street',
    urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}',
  ),
  BasemapConfig(
    name: 'Satellite',
    urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
  ),
  BasemapConfig(
    name: 'Terrain',
    urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Topo_Map/MapServer/tile/{z}/{y}/{x}',
  ),
  // Contour lines and hill shading: good for seeing the ground's shape.
  BasemapConfig(
    name: 'Topography',
    urlTemplate: 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
    subdomains: ['a', 'b', 'c'],
    maxNativeZoom: 17, // OpenTopoMap has no tiles past zoom 17
    attribution: '© OpenStreetMap contributors, SRTM · © OpenTopoMap',
  ),
];

/// A rectangle on the map, in degrees (used for "open the map on this area").
class MapBounds {
  final double south;
  final double west;
  final double north;
  final double east;

  const MapBounds({
    required this.south,
    required this.west,
    required this.north,
    required this.east,
  });
}

/// Credit line for the base-map tiles, shown on the map.
const String basemapAttribution = 'Tiles © Esri';

/// Text labels for the Map Layers sheet (same for both apps).
class LayersTexts {
  final String titleSuffix; // shown as "<appName> <titleSuffix>"
  final String infrastructureHeading;
  final String floodHeading;
  final String floodDescription;
  final String applyButton;
  final String resetButton;

  /// Badge on a vector layer that only renders on mobile (not on web).
  final String mobileOnlyBadge;

  /// Word after the active-layer count, e.g. "4 active".
  final String activeLabel;

  final String searchHint; // "Find a layer" (search box)
  final String noMatches; // shown when the search finds no layer
  final String turnOffAllButton; // "Turn off all"
  final String zoomToLayer; // tooltip of the zoom-to-layer button
  final String showNames; // tooltip of the show-names button
  final String opacityLabel; // "Opacity" (read out for the slider)

  const LayersTexts({
    required this.titleSuffix,
    required this.infrastructureHeading,
    required this.floodHeading,
    required this.floodDescription,
    required this.applyButton,
    required this.resetButton,
    this.mobileOnlyBadge = 'Mobile only',
    this.activeLabel = 'active',
    this.searchHint = 'Find a layer',
    this.noMatches = 'No layer matches your search.',
    this.turnOffAllButton = 'Turn off all',
    this.zoomToLayer = 'Zoom to layer',
    this.showNames = 'Show names on the map',
    this.opacityLabel = 'Opacity',
  });
}

/// The default Map Layers labels, shared by both apps.
const LayersTexts defaultLayersTexts = LayersTexts(
  titleSuffix: 'Layers',
  infrastructureHeading: 'HYDROLOGICAL INFRASTRUCTURE',
  floodHeading: 'FLOOD EXTENT RETURN PERIODS',
  floodDescription:
      'Select modeled scenarios to visualize potential inundation zones.',
  applyButton: 'Apply Changes',
  resetButton: 'Reset',
);

/// Text labels for the Home / Dashboard screen (same for both apps).
class DashboardTexts {
  // Stat cards
  final String totalStationsLabel; // "Total Stations"
  final String stationTypesLabel; // "Station Types"
  final String forecastingLabel; // "Forecasting"
  final String loginBadge; // "Login" (when forecasting needs a sign-in)

  // Favourites
  final String favouritesTitle; // "Favourite Stations"
  final String favouritesSubtitle; // "Quick access to your stations"
  final String viewDetails; // "View details"

  // Map preview
  final String mapTitle; // "Network Map"
  final String openMap; // "Open full map"

  // Station-type distribution
  final String typesTitle; // "Station Types"
  final String typesSubtitle; // "Share of each type in the network"
  final String showAll; // "Show all"
  final String showLess; // "Show less"

  // Errors
  final String loadError; // "Could not load dashboard data."
  final String retry; // "Retry"

  const DashboardTexts({
    required this.totalStationsLabel,
    required this.stationTypesLabel,
    required this.forecastingLabel,
    required this.loginBadge,
    required this.favouritesTitle,
    required this.favouritesSubtitle,
    required this.viewDetails,
    required this.mapTitle,
    required this.openMap,
    required this.typesTitle,
    required this.typesSubtitle,
    required this.showAll,
    required this.showLess,
    required this.loadError,
    required this.retry,
  });
}

/// The default Dashboard labels, shared by both apps.
const DashboardTexts defaultDashboardTexts = DashboardTexts(
  totalStationsLabel: 'Total Stations',
  stationTypesLabel: 'Station Types',
  forecastingLabel: 'Forecasting',
  loginBadge: 'Login',
  favouritesTitle: 'Favourite Stations',
  favouritesSubtitle: 'Quick access to your stations',
  viewDetails: 'View details',
  mapTitle: 'Network Map',
  openMap: 'Open full map',
  typesTitle: 'Station Types',
  typesSubtitle: 'Share of each type in the network',
  showAll: 'Show all',
  showLess: 'Show less',
  loadError: 'Could not load dashboard data.',
  retry: 'Retry',
);

/// Text labels for the More screen (same for both apps).
class MoreTexts {
  // Account section
  final String accountTitle; // "Account"
  final String emailLabel; // "Email"
  final String employeeIdLabel; // "Employee ID"
  final String divisionLabel; // "Division"

  // Preferences section
  final String preferencesTitle; // "Preferences"
  final String appearanceTitle; // "Appearance"
  final String lightLabel; // "Light"
  final String darkLabel; // "Dark"

  // About section
  final String aboutTitle; // "About"
  final String versionLabel; // "Software version"

  // Sign out
  final String signOutButton; // "Sign Out"
  final String signOutConfirmTitle; // "Sign out?"
  final String signOutConfirmMessage; // explains what happens
  final String cancelLabel; // "Cancel"

  const MoreTexts({
    required this.accountTitle,
    required this.emailLabel,
    required this.employeeIdLabel,
    required this.divisionLabel,
    required this.preferencesTitle,
    required this.appearanceTitle,
    required this.lightLabel,
    required this.darkLabel,
    required this.aboutTitle,
    required this.versionLabel,
    required this.signOutButton,
    required this.signOutConfirmTitle,
    required this.signOutConfirmMessage,
    required this.cancelLabel,
  });
}

/// The default More labels, shared by both apps.
const MoreTexts defaultMoreTexts = MoreTexts(
  accountTitle: 'Account',
  emailLabel: 'Email',
  employeeIdLabel: 'Employee ID',
  divisionLabel: 'Division',
  preferencesTitle: 'Preferences',
  appearanceTitle: 'Appearance',
  lightLabel: 'Light',
  darkLabel: 'Dark',
  aboutTitle: 'About',
  versionLabel: 'Software version',
  signOutButton: 'Sign Out',
  signOutConfirmTitle: 'Sign out?',
  signOutConfirmMessage: 'You will need to sign in again to use the app.',
  cancelLabel: 'Cancel',
);

/// Text labels for the Alerts screen (same for both apps).
class AlertsTexts {
  final String title; // "Active Alerts"
  final String activeSuffix; // "Active" -> "8 Active"
  final String filterAll; // "All"
  final String criticalLabel; // "Critical"
  final String warningLabel; // "Warning"
  final String infoLabel; // "Info"
  final String emptyTitle; // "All clear" (heading of the empty state)
  final String emptyMessage; // shown when a filter has no alerts

  /// Small tag shown while the alerts are sample data (there is no alerts
  /// service on the backend yet). Set it to '' to hide the tag.
  final String sampleDataLabel; // "Sample data"

  const AlertsTexts({
    required this.title,
    required this.activeSuffix,
    required this.filterAll,
    required this.criticalLabel,
    required this.warningLabel,
    required this.infoLabel,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.sampleDataLabel,
  });
}

/// The default Alerts labels, shared by both apps.
const AlertsTexts defaultAlertsTexts = AlertsTexts(
  title: 'Active Alerts',
  activeSuffix: 'Active',
  filterAll: 'All',
  criticalLabel: 'Critical',
  warningLabel: 'Warning',
  infoLabel: 'Info',
  emptyTitle: 'All clear',
  emptyMessage: 'No alerts in this category.',
  sampleDataLabel: 'Sample data',
);

/// Text labels for a station's detail page (same for both apps). Words like
/// {n}, {ago} and {value} are replaced with real numbers by the screen.
class StationDetailTexts {
  // Freshness of the newest reading
  final String liveLabel; // "Live"
  final String delayedLabel; // "Delayed"
  final String offlineLabel; // "Offline"
  final String updatedFormat; // "Updated {ago}"

  // States
  final String noDataTitle; // "No readings yet"
  final String noDataMessage;
  final String loadErrorTitle; // "Could not load station data"
  final String retry; // "Retry"

  // Gates
  final String gatesTitle; // "Gate Openings"
  final String gatesOpenFormat; // "{open} of {total} gates open"
  final String gatesAllClosed; // "All gates closed"
  final String gatesTileLabel; // "Gates Open"
  final String gatesTileOf; // "of {total}"
  final String gatesTotalOpening; // "Total opening {value} m"

  // Trends
  final String trendsTitle; // "Observation Trends"
  final String trendsSubtitle; // "{n} readings recorded"
  final String range24h; // "24H"
  final String range7d; // "7D"
  final String range30d; // "30D"
  final String rangeAll; // "All"

  // Summary
  final String summaryTitle; // "Summary"
  final String summarySubtitle; // "For the selected period"
  final String minLabel; // "Min"
  final String avgLabel; // "Avg"
  final String maxLabel; // "Max"

  // Metric notes under the big numbers
  final String changeIn24h; // "{value} {unit} in 24 h"
  final String last24hTotal; // "Last 24 h: {value} {unit}"
  final String peakLabel; // "Peak {value} {unit}"
  final String rangeNote; // "Low {min} · High {max}"

  // Recent readings table
  final String readingsTitle; // "Recent Readings"
  final String readingsSubtitle; // "Newest first"
  final String timeColumn; // "Time"
  final String gatesColumn; // "Gates open"
  final String showMore; // "Show more"
  final String showLess; // "Show less"

  // Location + information
  final String locationTitle; // "Location"
  final String infoTitle; // "Station Information"
  final String stationIdLabel; // "Station ID"
  final String typeLabel; // "Type"
  final String projectLabel; // "Project"
  final String coordinatesLabel; // "Coordinates"
  final String coverageLabel; // "Data coverage"
  final String coverageFormat; // "{n} readings · {from} – {to}"

  // Forecast stations
  final String forecastKind; // "Forecast station"
  final String forecastPeakLabel; // "Peak Flow"
  final String forecastAvgLabel; // "Average Flow"
  final String forecastPeakNote; // "at {time}"
  final String forecastAvgNote; // "Across {n} points"
  final String forecastChartTitle; // "Flow Rate Forecast"
  final String forecastChartSubtitle; // "{n} forecast points"
  final String forecastNoDataTitle; // "No forecast yet"
  final String forecastNoDataMessage;
  final String gaugeInfoTitle; // "Gauge Information"

  const StationDetailTexts({
    required this.liveLabel,
    required this.delayedLabel,
    required this.offlineLabel,
    required this.updatedFormat,
    required this.noDataTitle,
    required this.noDataMessage,
    required this.loadErrorTitle,
    required this.retry,
    required this.gatesTitle,
    required this.gatesOpenFormat,
    required this.gatesAllClosed,
    required this.gatesTileLabel,
    required this.gatesTileOf,
    required this.gatesTotalOpening,
    required this.trendsTitle,
    required this.trendsSubtitle,
    required this.range24h,
    required this.range7d,
    required this.range30d,
    required this.rangeAll,
    required this.summaryTitle,
    required this.summarySubtitle,
    required this.minLabel,
    required this.avgLabel,
    required this.maxLabel,
    required this.changeIn24h,
    required this.last24hTotal,
    required this.peakLabel,
    required this.rangeNote,
    required this.readingsTitle,
    required this.readingsSubtitle,
    required this.timeColumn,
    required this.gatesColumn,
    required this.showMore,
    required this.showLess,
    required this.locationTitle,
    required this.infoTitle,
    required this.stationIdLabel,
    required this.typeLabel,
    required this.projectLabel,
    required this.coordinatesLabel,
    required this.coverageLabel,
    required this.coverageFormat,
    required this.forecastKind,
    required this.forecastPeakLabel,
    required this.forecastAvgLabel,
    required this.forecastPeakNote,
    required this.forecastAvgNote,
    required this.forecastChartTitle,
    required this.forecastChartSubtitle,
    required this.forecastNoDataTitle,
    required this.forecastNoDataMessage,
    required this.gaugeInfoTitle,
  });
}

/// The default station-detail labels, shared by both apps.
const StationDetailTexts defaultStationDetailTexts = StationDetailTexts(
  liveLabel: 'Live',
  delayedLabel: 'Delayed',
  offlineLabel: 'Offline',
  updatedFormat: 'Updated {ago}',
  noDataTitle: 'No readings yet',
  noDataMessage: 'This station has not reported any observations.',
  loadErrorTitle: 'Could not load station data',
  retry: 'Retry',
  gatesTitle: 'Gate Openings',
  gatesOpenFormat: '{open} of {total} gates open',
  gatesAllClosed: 'All gates closed',
  gatesTileLabel: 'Gates Open',
  gatesTileOf: 'of {total}',
  gatesTotalOpening: 'Total opening {value} m',
  trendsTitle: 'Observation Trends',
  trendsSubtitle: '{n} readings recorded',
  range24h: '24H',
  range7d: '7D',
  range30d: '30D',
  rangeAll: 'All',
  summaryTitle: 'Summary',
  summarySubtitle: 'For the selected period',
  minLabel: 'Min',
  avgLabel: 'Avg',
  maxLabel: 'Max',
  changeIn24h: '{value} {unit} in 24 h',
  last24hTotal: 'Last 24 h: {value} {unit}',
  peakLabel: 'Peak {value} {unit}',
  rangeNote: 'Low {min} · High {max}',
  readingsTitle: 'Recent Readings',
  readingsSubtitle: 'Newest first',
  timeColumn: 'Time',
  gatesColumn: 'Gates open',
  showMore: 'Show more',
  showLess: 'Show less',
  locationTitle: 'Location',
  infoTitle: 'Station Information',
  stationIdLabel: 'Station ID',
  typeLabel: 'Type',
  projectLabel: 'Project',
  coordinatesLabel: 'Coordinates',
  coverageLabel: 'Data coverage',
  coverageFormat: '{n} readings · {from} – {to}',
  forecastKind: 'Forecast station',
  forecastPeakLabel: 'Peak Flow',
  forecastAvgLabel: 'Average Flow',
  forecastPeakNote: 'at {time}',
  forecastAvgNote: 'Across {n} points',
  forecastChartTitle: 'Flow Rate Forecast',
  forecastChartSubtitle: '{n} forecast points',
  forecastNoDataTitle: 'No forecast yet',
  forecastNoDataMessage: 'There is no forecast data for this station.',
  gaugeInfoTitle: 'Gauge Information',
);

/// Text labels for the Stations screen (same for both apps).
class StationsTexts {
  final String title; // "Monitoring Stations"
  final String countSuffix; // "Stations" -> "347 Stations"
  final String filterAll; // "All"
  final String favouritesLabel; // "Favourites" (filter chip)
  final String searchHint; // placeholder in the search box
  final String showingOf; // "Showing {shown} of {total}"
  final String favouritesSection; // "Favourites" (heading above the list)
  final String allSection; // "All stations" (heading above the list)
  final String emptyTitle; // "No stations found"
  final String emptyMessage; // shown when the search / filter matches nothing
  final String noFavourites; // shown when "Favourites" is chosen but empty
  final String loadError; // "Could not load stations."
  final String retry; // "Retry"
  final StationDetailTexts detail; // labels for a station's detail page

  const StationsTexts({
    required this.title,
    required this.countSuffix,
    required this.filterAll,
    required this.favouritesLabel,
    required this.searchHint,
    required this.showingOf,
    required this.favouritesSection,
    required this.allSection,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.noFavourites,
    required this.loadError,
    required this.retry,
    required this.detail,
  });
}

/// The default Stations labels, shared by both apps.
const StationsTexts defaultStationsTexts = StationsTexts(
  title: 'Monitoring Stations',
  countSuffix: 'Stations',
  filterAll: 'All',
  favouritesLabel: 'Favourites',
  searchHint: 'Search by name, ID or type',
  showingOf: 'Showing {shown} of {total}',
  favouritesSection: 'Favourites',
  allSection: 'All stations',
  emptyTitle: 'No stations found',
  emptyMessage: 'Try a different search or filter.',
  noFavourites:
      'No favourite stations yet. Tap the star on a station to add one.',
  loadError: 'Could not load stations.',
  retry: 'Retry',
  detail: defaultStationDetailTexts,
);

/// Text labels for the map tools (north arrow, measure, ground profile).
/// Same for both apps (identical UI).
class MapToolsTexts {
  final String northUp; // tooltip of the north arrow
  final String measureTitle; // "Measure distance"
  final String profileTitle; // "Ground profile"
  final String tapToAddPoints; // hint before any point is placed
  final String tapToAddMore; // hint after the first point
  final String totalLabel; // "Total"
  final String undo; // "Undo"
  final String clear; // "Clear"
  final String close; // "Close"
  final String showProfile; // button that reads the ground along the line
  final String loadingProfile; // shown while the profile is read
  final String profileError; // shown when the profile could not be read
  final String lowestLabel; // "Lowest"
  final String highestLabel; // "Highest"
  final String elevationUnit; // "m"
  final String metresUnit; // "m"
  final String kilometresUnit; // "km"

  const MapToolsTexts({
    required this.northUp,
    required this.measureTitle,
    required this.profileTitle,
    required this.tapToAddPoints,
    required this.tapToAddMore,
    required this.totalLabel,
    required this.undo,
    required this.clear,
    required this.close,
    required this.showProfile,
    required this.loadingProfile,
    required this.profileError,
    required this.lowestLabel,
    required this.highestLabel,
    required this.elevationUnit,
    required this.metresUnit,
    required this.kilometresUnit,
  });
}

/// The default map tool labels, shared by both apps.
const MapToolsTexts defaultMapToolsTexts = MapToolsTexts(
  northUp: 'Turn the map back to north',
  measureTitle: 'Measure distance',
  profileTitle: 'Ground profile',
  tapToAddPoints: 'Tap the map to place the first point.',
  tapToAddMore: 'Tap to add more points.',
  totalLabel: 'Total',
  undo: 'Undo',
  clear: 'Clear',
  close: 'Close',
  showProfile: 'Show profile',
  loadingProfile: 'Reading the ground along the line…',
  profileError: 'The ground profile could not be read. Try again.',
  lowestLabel: 'Lowest',
  highestLabel: 'Highest',
  elevationUnit: 'm',
  metresUnit: 'm',
  kilometresUnit: 'km',
);

/// Text labels for the weather forecast (map overlay + panel).
/// Same for both apps (identical UI).
class WeatherTexts {
  final String toggleLabel; // "Rainfall Forecast" (map layer toggle)
  final String panelTitle; // "Weather Forecast" (card title)
  final String rainfallLabel; // "Rainfall"
  final String temperatureLabel; // "Temperature"
  final String humidityLabel; // "Humidity"
  final String windLabel; // "Wind"
  final String loadingLabel; // shown while fetching
  final String unavailableLabel; // shown when the weather service is down
  final String tapHint; // "Tap the map for a local forecast"
  final String timeHeading; // "Time" (row label in the forecast table)
  final String rainUnit; // "mm"
  final String tempUnit; // "°C"
  final String humidityUnit; // "%"
  final String windUnit; // "km/h"

  const WeatherTexts({
    required this.toggleLabel,
    required this.panelTitle,
    required this.rainfallLabel,
    required this.temperatureLabel,
    required this.humidityLabel,
    required this.windLabel,
    required this.loadingLabel,
    required this.unavailableLabel,
    required this.tapHint,
    required this.timeHeading,
    required this.rainUnit,
    required this.tempUnit,
    required this.humidityUnit,
    required this.windUnit,
  });
}

/// The default weather labels, shared by both apps.
const WeatherTexts defaultWeatherTexts = WeatherTexts(
  toggleLabel: 'Rainfall Forecast',
  panelTitle: 'Weather Forecast',
  rainfallLabel: 'Rainfall',
  temperatureLabel: 'Temperature',
  humidityLabel: 'Humidity',
  windLabel: 'Wind',
  loadingLabel: 'Loading forecast…',
  unavailableLabel: 'Weather service is not available right now.',
  tapHint: 'Tap the map for a local forecast',
  timeHeading: 'Time',
  rainUnit: 'mm',
  tempUnit: '°C',
  humidityUnit: '%',
  windUnit: 'km/h',
);

/// Weather forecast settings (all come through the backend proxy, never the
/// weather service directly). Same defaults for both apps.
class WeatherConfig {
  final String provider; // forecast model, e.g. "gfs"
  final String rainfallLayer; // tile layer name on the proxy, e.g. "rainfall"
  final double tileOpacity; // how see-through the rainfall overlay is
  final int minZoom; // lowest zoom the proxy serves rainfall tiles for
  final int maxZoom; // highest zoom the proxy serves rainfall tiles for
  final WeatherTexts texts;

  const WeatherConfig({
    required this.provider,
    required this.rainfallLayer,
    required this.tileOpacity,
    required this.minZoom,
    required this.maxZoom,
    required this.texts,
  });
}

/// The default weather settings, shared by both apps.
const WeatherConfig defaultWeatherConfig = WeatherConfig(
  provider: 'gfs',
  rainfallLayer: 'rainfall',
  tileOpacity: 0.75,
  minZoom: 0,
  maxZoom: 6,
  texts: defaultWeatherTexts,
);

/// Everything that can differ between Cocon DSS and Nasik DSS.
///
/// Build one of these per app (see cocon_config.dart / nasik_config.dart),
/// and pick the active one in active_config.dart.
class AppConfig {
  // --- Branding / text ---
  final String appName; // short name, e.g. "KIDC - Hydrology"
  final String agencyName; // full agency name
  final String agencyDivision; // division / address line

  // --- Login page content (app-specific) ---
  final String loginHeadline; // the big title on the login hero
  final String loginSubtitle; // the paragraph under the headline
  final List<String> loginFeatures; // the feature chips
  final String copyright; // footer line under the sign-in card
  final LoginTexts login; // shared UI labels

  // --- Navigation & map ---
  final List<NavItemConfig> navItems; // bottom navigation tabs
  final List<BasemapConfig> basemaps; // map base-layer options
  final LayersTexts layersTexts; // labels for the Map Layers sheet

  // Where the map opens (its center and zoom).
  final double mapCenterLat;
  final double mapCenterLng;
  final double mapInitialZoom;
  // If set, the map opens zoomed to fit this area instead (e.g. the basin).
  final MapBounds? mapStartBounds;
  // The basemap (by name) selected when the map first opens.
  final String defaultBasemap;
  final DashboardTexts dashboard; // labels for the Home / Dashboard screen
  final String
  regionalNetworkName; // subtitle on the Regional Distribution card
  final MoreTexts more; // labels for the More screen
  final AlertsTexts alerts; // labels for the Alerts screen
  final StationsTexts stations; // labels for the Stations screen
  final WeatherConfig weather; // rainfall overlay + forecast settings
  final MapToolsTexts mapTools; // labels for the map tools
  final PointPopupTexts pointPopup; // labels for the tapped-point card
  // Links forecast points to the RTDAS stations that measure them.
  final List<LiveReadingLink> liveReadingLinks;
  final FloodLibraryTexts floodLibrary; // labels for the Flood maps tab
  final RainTexts rain; // labels for the Rain & stations tab

  // --- Data ---
  final ApiConfig api;
  final List<MapLayerConfig> mapLayers;
  final List<ReturnPeriodConfig> floodReturnPeriods;

  // --- Look ---
  final ThemeConfig theme;

  const AppConfig({
    required this.appName,
    required this.agencyName,
    required this.agencyDivision,
    required this.loginHeadline,
    required this.loginSubtitle,
    required this.loginFeatures,
    required this.copyright,
    required this.login,
    required this.navItems,
    required this.basemaps,
    required this.layersTexts,
    required this.mapCenterLat,
    required this.mapCenterLng,
    required this.mapInitialZoom,
    this.mapStartBounds,
    this.defaultBasemap = 'Street',
    required this.dashboard,
    required this.regionalNetworkName,
    required this.more,
    required this.alerts,
    required this.stations,
    required this.weather,
    this.mapTools = defaultMapToolsTexts,
    this.pointPopup = defaultPointPopupTexts,
    this.liveReadingLinks = const [],
    this.floodLibrary = defaultFloodLibraryTexts,
    this.rain = defaultRainTexts,
    required this.api,
    required this.mapLayers,
    required this.floodReturnPeriods,
    required this.theme,
  });
}
