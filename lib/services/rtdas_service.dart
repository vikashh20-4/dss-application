import '../config/active_config.dart';
import '../core/network/get_request.dart';
import '../models/api_result.dart';

/// Small child functions over the shared network layer for RTDAS real-time
/// observations. Both endpoints are open (no token needed).

/// Latest single observation for a station.
/// GET /rtdas-stations/latest?station_id=...&station_type=...
Future<ApiResult> fetchRtdasLatest(String stationId, String stationType) {
  return getRequest(
    activeConfig.api.path('rtdasLatest'),
    query: {
      'station_id': stationId,
      if (stationType.isNotEmpty) 'station_type': stationType,
    },
  );
}

/// Full observation history for a station, optionally within a date range.
/// GET /rtdas-stations/historical?station_id=...&station_type=...
Future<ApiResult> fetchRtdasHistorical(
  String stationId,
  String stationType, {
  String? fromDate,
  String? toDate,
}) {
  return getRequest(
    activeConfig.api.path('rtdasHistorical'),
    query: {
      'station_id': stationId,
      if (stationType.isNotEmpty) 'station_type': stationType,
      if (fromDate != null && fromDate.isNotEmpty) 'from_date': fromDate,
      if (toDate != null && toDate.isNotEmpty) 'to_date': toDate,
    },
  );
}
