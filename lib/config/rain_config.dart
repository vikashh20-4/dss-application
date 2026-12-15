// Settings for the Rain & stations tab of the Layers panel: the 3 hour
// rainfall map switch and the rainfall forecast card of a basin or a
// catchment.

/// One weather model the rainfall card can read (ICON, GFS, ECMWF).
class RainModel {
  final String id; // sent to the backend, e.g. 'gfs'
  final String label; // shown on the chip, e.g. 'GFS'

  const RainModel(this.id, this.label);
}

/// Text labels for the Rain & stations tab. Same for both apps.
/// `{name}` and `{h}` are replaced in the code.
class RainTexts {
  final String tabRain; // the tab: "Rain & stations"
  final String mapTitle; // the switch card: "3 hour rainfall"
  final String mapNote; // what the switch shows
  final String cardTitle; // "Rainfall forecast"
  final String basinName; // "{name} Basin"
  final String areaLabel; // "Area"
  final String sumLabel; // "Next {h} h"
  final String dayOneLabel; // label of the 24 h total
  final String twoDaysLabel; // label of the 48 h total
  final String chartTitle; // "Every 3 hours, next 2 days"
  final String rainUnit; // "mm"
  final String volumeUnit; // "MCM"
  final String areaUnit; // "km²"
  final String loading;
  final String error;
  final String retry;
  final String close;

  const RainTexts({
    required this.tabRain,
    required this.mapTitle,
    required this.mapNote,
    required this.cardTitle,
    required this.basinName,
    required this.areaLabel,
    required this.sumLabel,
    required this.dayOneLabel,
    required this.twoDaysLabel,
    required this.chartTitle,
    required this.rainUnit,
    required this.volumeUnit,
    required this.areaUnit,
    required this.loading,
    required this.error,
    required this.retry,
    required this.close,
  });
}

const RainTexts defaultRainTexts = RainTexts(
  tabRain: 'Rain & stations',
  mapTitle: '3 hour rainfall',
  mapNote:
      'Forecast rainfall on the map, with a time slider. '
      'Tap the map to see the rain at that spot.',
  cardTitle: 'Rainfall forecast',
  basinName: '{name} Basin',
  areaLabel: 'Area',
  sumLabel: 'Next {h} h',
  dayOneLabel: 'Day 1 (24 h)',
  twoDaysLabel: 'Days 1 + 2 (48 h)',
  chartTitle: 'Rain every 3 hours, next 2 days',
  rainUnit: 'mm',
  volumeUnit: 'MCM',
  areaUnit: 'km²',
  loading: 'Working out the rainfall over this area…',
  error: 'Could not read the rainfall forecast.',
  retry: 'Try again',
  close: 'Close',
);

/// The weather models, in the order the portal shows them.
const List<RainModel> defaultRainModels = [
  RainModel('icon', 'ICON'),
  RainModel('gfs', 'GFS'),
  RainModel('ecmwf', 'ECMWF'),
];

/// The model the card opens on (the portal starts on GFS).
const String defaultRainModelId = 'gfs';

/// The totals the card lists, in hours from the start (08:30 IST).
const List<int> rainSumHours = [3, 6, 12, 24, 48];
