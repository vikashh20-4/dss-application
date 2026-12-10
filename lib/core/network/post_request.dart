import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../models/api_result.dart';
import 'api_headers.dart';
import 'api_sender.dart';

/// Makes a POST request to [path] (e.g. '/auth/login') with a JSON [body].
/// [extraHeaders] are added to the usual headers (e.g. a Cookie).
Future<ApiResult> postRequest(
  String path, {
  Object? body,
  Map<String, String>? extraHeaders,
}) {
  return sendRequest(
    () => http.post(
      buildUri(path),
      headers: {...ApiHeaders.build(), ...?extraHeaders},
      body: jsonEncode(body),
    ),
  );
}
