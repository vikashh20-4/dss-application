import 'package:flutter/material.dart';

// Settings for the Flood maps tab of the Layers panel.

/// The tabs of the Layers panel. Each layer says which tab it is listed in.
enum MapLayerTab {
  layers, // "Map layers": stations, rivers, basins, boundaries, ...
  flood, // "Flood maps": flood extents, dam break results, ...
  rain, // "Rain & stations": station types, rainfall forecast
}

/// One colour class of a layer, e.g. hazard class "H3" in yellow.
///
/// For an area layer, an area whose [MapLayerConfig.classField] value equals
/// [value] is drawn in [color]. For a raster layer (an image drawn by the
/// server) the classes are only used for the legend.
class AreaClass {
  final String value; // the value in the data, e.g. '3' or 'urban'
  final String label; // what the legend says, e.g. 'H3 (9.8 km²)'
  final Color color;

  const AreaClass(this.value, this.label, this.color);
}

/// Text labels for the flood library card (the discharge slider).
/// Same for both apps (identical UI). `{q}` is replaced with the discharge.
class FloodLibraryTexts {
  final String title; // "Flood extent library"
  final String description; // what the library is
  final String showLabel; // the on/off switch: "Show the selected discharge"
  final String depthLabel; // "Depth"
  final String waterLevelLabel; // "Water surface level"
  final String dischargeUnit; // "m³/s"
  final String smaller; // tooltip: "Smaller discharge"
  final String larger; // tooltip: "Larger discharge"
  final String levelsHeading; // "Water level at the gauges"
  final String loading; // shown while the library loads
  final String error; // shown when the library could not be read
  final String depthLegend; // legend title: "Flood depth"
  final String waterLevelLegend; // legend title: "Water surface level"
  final String legendNote; // "{q} m³/s at CWC Nasik"
  final String tabLayers; // the "Map layers" tab of the Layers panel
  final String tabFlood; // the "Flood maps" tab of the Layers panel

  const FloodLibraryTexts({
    required this.title,
    required this.description,
    required this.showLabel,
    required this.depthLabel,
    required this.waterLevelLabel,
    required this.dischargeUnit,
    required this.smaller,
    required this.larger,
    required this.levelsHeading,
    required this.loading,
    required this.error,
    required this.depthLegend,
    required this.waterLevelLegend,
    required this.legendNote,
    required this.tabLayers,
    required this.tabFlood,
  });
}

/// The default flood labels, shared by both apps.
const FloodLibraryTexts defaultFloodLibraryTexts = FloodLibraryTexts(
  title: 'Flood extent library',
  description:
      'Area under water for a steady release from Gangapur Dam, '
      'by the discharge at CWC Nasik.',
  showLabel: 'Show the selected discharge',
  depthLabel: 'Depth',
  waterLevelLabel: 'Water surface level',
  dischargeUnit: 'm³/s',
  smaller: 'Smaller discharge',
  larger: 'Larger discharge',
  levelsHeading: 'Water level at the gauges',
  loading: 'Loading the flood library…',
  error: 'The flood library could not be read. Try again.',
  depthLegend: 'Flood depth',
  waterLevelLegend: 'Water surface level',
  legendNote: '{q} m³/s at CWC Nasik',
  tabLayers: 'Map layers',
  tabFlood: 'Flood maps',
);

/// The legend of the flood library's depth picture (same colours the
/// server draws with).
const List<AreaClass> floodDepthClasses = [
  AreaClass('0', 'up to 0.3 m', Color(0xFFC6E0F4)),
  AreaClass('1', '0.3 to 0.5 m', Color(0xFFA5CEEC)),
  AreaClass('2', '0.5 to 1.0 m', Color(0xFF82BAE2)),
  AreaClass('3', '1.0 to 2.0 m', Color(0xFF60A4D6)),
  AreaClass('4', '2.0 to 3.0 m', Color(0xFF428CC8)),
  AreaClass('5', '3.0 to 5.0 m', Color(0xFF2A72B6)),
  AreaClass('6', '5.0 to 7.5 m', Color(0xFF1858A0)),
  AreaClass('7', '7.5 to 15.0 m', Color(0xFF0C3E82)),
  AreaClass('8', 'over 15.0 m', Color(0xFF06265C)),
];

/// The legend of the flood library's water surface level picture.
const List<AreaClass> floodWaterLevelClasses = [
  AreaClass('0', 'up to 540 m', Color(0xFF709AF8)),
  AreaClass('1', '540 to 545 m', Color(0xFF70BCF8)),
  AreaClass('2', '545 to 550 m', Color(0xFF37E5E8)),
  AreaClass('3', '550 to 555 m', Color(0xFF51E58A)),
  AreaClass('4', '555 to 560 m', Color(0xFFC6F267)),
  AreaClass('5', '560 to 565 m', Color(0xFFEE6163)),
  AreaClass('6', '565 to 575 m', Color(0xFFF27D39)),
  AreaClass('7', '575 to 585 m', Color(0xFFE32428)),
  AreaClass('8', '585 to 595 m', Color(0xFFA80A0D)),
  AreaClass('9', 'over 595 m', Color(0xFF680608)),
];
