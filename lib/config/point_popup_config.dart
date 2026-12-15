// Settings for the card that opens when a point on the map is tapped
// (a dam, a river gauge, an RTDAS station, ...).

/// One RTDAS station, as the `/rtdas-stations/latest` endpoint needs it.
class RtdasStationRef {
  final String id; // e.g. '73B57946'
  final String type; // e.g. 'AWLG-Dam'

  const RtdasStationRef(this.id, this.type);
}

/// Links a forecast point on the map to the RTDAS stations that measure it,
/// so its card can show the live water level and gate openings.
///
/// The forecast points carry no station id, so the link is made by name:
/// the point whose name contains [nameContains] (any case) uses these
/// stations. The same list is kept in the web portal.
class LiveReadingLink {
  final String nameContains; // e.g. 'gautami'
  final RtdasStationRef level; // the station that measures the water level
  final List<RtdasStationRef> gateStations; // stations that read the gates
  final int gates; // how many gates the dam has (0 = no gates)

  const LiveReadingLink({
    required this.nameContains,
    required this.level,
    this.gateStations = const [],
    this.gates = 0,
  });
}

/// Text labels for the point card. Same for both apps (identical UI).
/// `{n}` and `{open}` are replaced with numbers.
class PointPopupTexts {
  final String damLabel; // small label above a dam's name
  final String gaugeLabel; // small label above a river gauge's name
  final String liveBadge; // "Live RTDAS"
  final String levelLabel; // "Level"
  final String gatesLabel; // "Gates"
  final String allGatesClosed; // "All {n} closed"
  final String someGatesOpen; // "{open} of {n} open"
  final String noGateData; // "No gate data"
  final String noLiveReading; // shown when no reading came back
  final String openForecast; // button: open the forecast page
  final String openStation; // button: open the station's data page
  final String close; // "Close"
  final String chooseTitle; // "{n} places here"
  final String chooseHint; // "Choose one to open"

  const PointPopupTexts({
    required this.damLabel,
    required this.gaugeLabel,
    required this.liveBadge,
    required this.levelLabel,
    required this.gatesLabel,
    required this.allGatesClosed,
    required this.someGatesOpen,
    required this.noGateData,
    required this.noLiveReading,
    required this.openForecast,
    required this.openStation,
    required this.close,
    required this.chooseTitle,
    required this.chooseHint,
  });
}

/// The default point card labels, shared by both apps.
const PointPopupTexts defaultPointPopupTexts = PointPopupTexts(
  damLabel: 'Dam',
  gaugeLabel: 'River gauge',
  liveBadge: 'Live RTDAS',
  levelLabel: 'Level',
  gatesLabel: 'Gates',
  allGatesClosed: 'All {n} closed',
  someGatesOpen: '{open} of {n} open',
  noGateData: 'No gate data',
  noLiveReading: 'No live reading right now.',
  openForecast: 'Forecast',
  openStation: 'Station data',
  close: 'Close',
  chooseTitle: '{n} places here',
  chooseHint: 'Choose one to open',
);
