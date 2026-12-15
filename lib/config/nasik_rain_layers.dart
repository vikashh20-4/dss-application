import 'package:flutter/material.dart';

import 'app_config.dart';

// The Rain & stations tab of the Nasik app: the same layers, names and
// colours as the web portal. Each station layer shows one kind of RTDAS
// station (picked by its station_type) from the one station list.

const String _stations = 'Observed at stations (RTDAS)';
const String _areaForecast = 'Rainfall forecast by catchment and basin';
const String _stationList = '/rtdas-stations/';

// Marker icons, one per kind of measurement.
const IconData _rain = Icons.water_drop_rounded;
const IconData _reservoir = Icons.waves_rounded;
const IconData _river = Icons.water_rounded;
const IconData _weather = Icons.cloud_rounded;
const IconData _evaporation = Icons.wb_sunny_rounded;
const IconData _gate = Icons.view_week_rounded;

// Colours, the same as the portal.
const Color _rainBlue = Color(0xFF2563EB);
const Color _reservoirNavy = Color(0xFF003057);
const Color _riverTeal = Color(0xFF0E7490);
const Color _weatherAmber = Color(0xFFB45309);
const Color _evaporationViolet = Color(0xFF6D28D9);
const Color _gateOrange = Color(0xFFC2410C);

const List<MapLayerConfig> nasikRainLayers = [
  // --- Observed at stations (RTDAS) ---
  // Each layer keeps the stations whose station_type is in pointTypes.
  MapLayerConfig(
    id: 'rtdas-ars',
    title: 'Rain gauge (ARS)',
    group: _stations,
    kind: MapLayerKind.point,
    path: _stationList,
    color: _rainBlue,
    markerIcon: _rain,
    pointTypeField: 'station_type',
    pointTypes: ['ARS'],
    tab: MapLayerTab.rain,
  ),
  MapLayerConfig(
    id: 'rtdas-arg-epan',
    title: 'Rain gauge and evaporation (ARG+EPAN)',
    group: _stations,
    kind: MapLayerKind.point,
    path: _stationList,
    color: _rainBlue,
    markerIcon: _rain,
    pointTypeField: 'station_type',
    pointTypes: ['ARS+E pan'],
    tab: MapLayerTab.rain,
  ),
  MapLayerConfig(
    id: 'rtdas-awlg-dam',
    title: 'Reservoir level (AWLG-DAM)',
    group: _stations,
    kind: MapLayerKind.point,
    path: _stationList,
    color: _reservoirNavy,
    markerIcon: _reservoir,
    pointTypeField: 'station_type',
    pointTypes: ['AWLG-Dam'],
    tab: MapLayerTab.rain,
  ),
  MapLayerConfig(
    id: 'rtdas-ars-awlg-dam',
    title: 'Reservoir level and rain (ARS+AWLG-DAM)',
    group: _stations,
    kind: MapLayerKind.point,
    path: _stationList,
    color: _reservoirNavy,
    markerIcon: _reservoir,
    pointTypeField: 'station_type',
    pointTypes: ['ARS+AWLG-Dam'],
    tab: MapLayerTab.rain,
  ),
  MapLayerConfig(
    id: 'rtdas-arg-awlg-dam-gate',
    title: 'Reservoir level, gate opening and rain (ARG+AWLG-DAM+GATE)',
    group: _stations,
    kind: MapLayerKind.point,
    path: _stationList,
    color: _reservoirNavy,
    markerIcon: _reservoir,
    pointTypeField: 'station_type',
    pointTypes: ['ARS+AWLG-Dam+Gate'],
    tab: MapLayerTab.rain,
  ),
  MapLayerConfig(
    id: 'rtdas-awlg-river',
    title: 'River level (AWLG-RIVER)',
    group: _stations,
    kind: MapLayerKind.point,
    path: _stationList,
    color: _riverTeal,
    markerIcon: _river,
    pointTypeField: 'station_type',
    pointTypes: ['AWLG-River'],
    tab: MapLayerTab.rain,
  ),
  MapLayerConfig(
    id: 'rtdas-arg-awlg-river',
    title: 'River level and rain (ARG+AWLG-RIVER)',
    group: _stations,
    kind: MapLayerKind.point,
    path: _stationList,
    color: _riverTeal,
    markerIcon: _river,
    pointTypeField: 'station_type',
    pointTypes: ['ARS+AWLG-River'],
    tab: MapLayerTab.rain,
  ),
  MapLayerConfig(
    id: 'rtdas-awlg-ods-gate',
    title: 'Level and gate opening (AWLG-ODS+GATE)',
    group: _stations,
    kind: MapLayerKind.point,
    path: _stationList,
    color: _riverTeal,
    markerIcon: _river,
    pointTypeField: 'station_type',
    pointTypes: ['AWLG-Dam+Gate'],
    tab: MapLayerTab.rain,
  ),
  MapLayerConfig(
    id: 'rtdas-arg-awlg-ods-epan',
    title: 'Level, rain and evaporation (ARG+AWLG-ODS+EPAN)',
    group: _stations,
    kind: MapLayerKind.point,
    path: _stationList,
    color: _riverTeal,
    markerIcon: _river,
    pointTypeField: 'station_type',
    pointTypes: ['ARS+AWLG-Dam+E pan'],
    tab: MapLayerTab.rain,
  ),
  MapLayerConfig(
    id: 'rtdas-aws',
    title: 'Weather station (AWS)',
    group: _stations,
    kind: MapLayerKind.point,
    path: _stationList,
    color: _weatherAmber,
    markerIcon: _weather,
    pointTypeField: 'station_type',
    pointTypes: ['AWS'],
    tab: MapLayerTab.rain,
  ),
  // Not a layer on the portal; added so these 4 stations are not missing.
  MapLayerConfig(
    id: 'rtdas-arg-aws',
    title: 'Weather station and rain (ARG+AWS)',
    group: _stations,
    kind: MapLayerKind.point,
    path: _stationList,
    color: _weatherAmber,
    markerIcon: _weather,
    pointTypeField: 'station_type',
    pointTypes: ['ARS+AWS'],
    tab: MapLayerTab.rain,
  ),
  MapLayerConfig(
    id: 'rtdas-arg-aws-epan',
    title: 'Weather station, rain and evaporation (ARG+AWS+EPAN)',
    group: _stations,
    kind: MapLayerKind.point,
    path: _stationList,
    color: _weatherAmber,
    markerIcon: _weather,
    pointTypeField: 'station_type',
    pointTypes: ['ARS+AWS+E pan'],
    tab: MapLayerTab.rain,
  ),
  MapLayerConfig(
    id: 'rtdas-epan',
    title: 'Evaporation pan (EPAN)',
    group: _stations,
    kind: MapLayerKind.point,
    path: _stationList,
    color: _evaporationViolet,
    markerIcon: _evaporation,
    pointTypeField: 'station_type',
    pointTypes: ['E pan'],
    tab: MapLayerTab.rain,
  ),
  MapLayerConfig(
    id: 'rtdas-gate',
    title: 'Gate opening (GATE)',
    group: _stations,
    kind: MapLayerKind.point,
    path: _stationList,
    color: _gateOrange,
    markerIcon: _gate,
    pointTypeField: 'station_type',
    pointTypes: ['Gate'],
    tab: MapLayerTab.rain,
  ),
  MapLayerConfig(
    id: 'rtdas-arg-gate',
    title: 'Gate opening and rain (ARG+GATE)',
    group: _stations,
    kind: MapLayerKind.point,
    path: _stationList,
    color: _gateOrange,
    markerIcon: _gate,
    pointTypeField: 'station_type',
    pointTypes: ['ARS+Gate'],
    tab: MapLayerTab.rain,
  ),

  // --- Rainfall forecast by catchment and basin ---
  // Tap a point: the rainfall over the catchment that drains to it.
  MapLayerConfig(
    id: 'catchment-forecast',
    title: 'Catchment rainfall forecast',
    group: _areaForecast,
    kind: MapLayerKind.point,
    path: '/geojson/NashikDSS_Catchment_Forecast_Layer_v01_P.geojson',
    color: Color(0xFF0284C7),
    markerIcon: Icons.thunderstorm_rounded,
    showLabels: true,
    tab: MapLayerTab.rain,
    opensRainfall: true,
    rainfallAreaPath:
        '/geojson/NashikDSS_Catchment_Forecast_Layer_v01_R.geojson',
    rainfallMatchField: 'UID',
  ),
  // Tap a basin: the rainfall over that whole river basin.
  MapLayerConfig(
    id: 'basin-forecast',
    title: 'Basin rainfall forecast',
    group: _areaForecast,
    kind: MapLayerKind.polygon,
    path: '/geojson/DSS_Nashik_Catchment_Ids.geojson',
    color: Color(0xFF3B82F6),
    strokeWidth: 2,
    fillOpacity: 0.35,
    tab: MapLayerTab.rain,
    opensRainfall: true,
  ),
];
