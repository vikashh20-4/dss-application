import '../models/alert_record.dart';

/// Sample alerts, used until the real backend is connected.
///
/// Later this becomes a small child function that calls
/// `apiClient.get(activeConfig.api.path('alerts'))` and maps the JSON.
List<AlertRecord> sampleAlerts() {
  return const [
    AlertRecord(
      severity: AlertSeverity.critical,
      title: 'Critical Overflow',
      station: 'Station S-22',
      time: '2m ago',
      description: 'Water level 4.2m above seasonal norm.',
    ),
    AlertRecord(
      severity: AlertSeverity.warning,
      title: 'PH Variance',
      station: 'Central Basin',
      time: '18m ago',
      description: 'Acidity levels rising beyond safe thresholds.',
    ),
    AlertRecord(
      severity: AlertSeverity.critical,
      title: 'Sensor Failure',
      station: 'Station N-41',
      time: '1h ago',
      description: 'Network connection lost during storm surge.',
    ),
    AlertRecord(
      severity: AlertSeverity.warning,
      title: 'Rainfall Spike',
      station: 'Koyna Catchment',
      time: '2h ago',
      description: 'Intensity exceeded the 50mm/hr forecast.',
    ),
    AlertRecord(
      severity: AlertSeverity.info,
      title: 'Gate Operation',
      station: 'Koyna Dam',
      time: '3h ago',
      description: 'Radial gate #4 opened to 30% for controlled release.',
    ),
    AlertRecord(
      severity: AlertSeverity.warning,
      title: 'Reservoir Level',
      station: 'Bhatsa Dam',
      time: '6h ago',
      description: 'Approaching 85% of full reservoir capacity.',
    ),
    AlertRecord(
      severity: AlertSeverity.info,
      title: 'Telemetry Restored',
      station: 'Station B-12',
      time: '5h ago',
      description: 'Data feed back online after scheduled maintenance.',
    ),
    AlertRecord(
      severity: AlertSeverity.warning,
      title: 'Battery Low',
      station: 'Station W-09',
      time: '8h ago',
      description: 'Backup power at 15%. On-site service recommended.',
    ),
  ];
}
