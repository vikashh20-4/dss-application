import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../models/api_result.dart';
import 'api_headers.dart';
import 'api_sender.dart';

/// Makes a PUT request to [path] with a JSON [body].
Future<ApiResult> putRequest(String path, {Object? body}) {
  return sendRequest(
    () => http.put(
      buildUri(path),
      headers: ApiHeaders.build(),
      body: jsonEncode(body),
    ),
  );
}
