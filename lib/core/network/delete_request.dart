import 'package:http/http.dart' as http;
import '../../models/api_result.dart';
import 'api_headers.dart';
import 'api_sender.dart';

/// Makes a DELETE request to [path].
Future<ApiResult> deleteRequest(String path) {
  return sendRequest(
    () => http.delete(buildUri(path), headers: ApiHeaders.build()),
  );
}
