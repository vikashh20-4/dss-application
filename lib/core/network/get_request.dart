import 'package:http/http.dart' as http;
import '../../models/api_result.dart';
import 'api_headers.dart';
import 'api_sender.dart';

/// Makes a GET request to [path] (e.g. '/rtdas-stations/latest').
/// Pass [query] for query-string parameters.
Future<ApiResult> getRequest(String path, {Map<String, dynamic>? query}) {
  return sendRequest(
    () => http.get(buildUri(path, query), headers: ApiHeaders.build()),
  );
}
