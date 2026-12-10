import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../models/api_result.dart';
import '../session_store.dart';
import 'api_env.dart';
import 'session_refresher.dart';

/// The shared core of the network layer.
///
/// Every method file (get_request, post_request, ...) builds its request and
/// hands it to [sendRequest], which does the work that is the same for all of
/// them: timeout, decode the JSON, decide success, and read a clean error.
const Duration _timeout = Duration(seconds: 20);

/// Builds the full URL (base + prefix + path) and adds query parameters.
Uri buildUri(String path, [Map<String, dynamic>? query]) {
  final uri = Uri.parse(ApiEnv.url(path));
  if (query == null || query.isEmpty) return uri;
  return uri.replace(
    queryParameters: query.map((key, value) => MapEntry(key, '$value')),
  );
}

/// Runs one HTTP call and turns it into a clean [ApiResult].
Future<ApiResult> sendRequest(Future<http.Response> Function() run) async {
  try {
    var res = await run().timeout(_timeout);

    // Login and refresh hand us the refresh token as a cookie. Keep it.
    await _rememberRefreshCookie(res);

    // The access token ran out: get a new one quietly and try once more.
    // (`run` builds its headers fresh, so the retry uses the new token.)
    if (res.statusCode == 401 && SessionStore.hasSession) {
      final outcome = await SessionRefresher.refresh();
      if (outcome == RefreshOutcome.refreshed) {
        res = await run().timeout(_timeout);
      } else if (outcome == RefreshOutcome.rejected) {
        // The saved login is dead for good: forget it.
        await SessionStore.clear();
      }
    }

    final body = res.body.isEmpty ? null : jsonDecode(res.body);
    final ok = res.statusCode >= 200 && res.statusCode < 300;
    return ApiResult(
      ok: ok,
      statusCode: res.statusCode,
      data: ok ? body : null,
      error: ok
          ? null
          : (readError(body) ?? 'Request failed (${res.statusCode}).'),
    );
  } catch (_) {
    // Network down, timeout, blocked by CORS, bad JSON, etc.
    return const ApiResult(
      ok: false,
      statusCode: 0,
      error: 'Network error. Please check your connection and try again.',
    );
  }
}

/// Saves the refresh token if this response carries one in `Set-Cookie`.
Future<void> _rememberRefreshCookie(http.Response res) async {
  final token = SessionStore.readRefreshCookie(res.headers['set-cookie']);
  if (token == null) return;
  SessionStore.refreshToken = token;
  await SessionStore.save();
}

/// Reads a friendly message from a FastAPI error body.
/// FastAPI returns `{"detail": "..."}` or `{"detail": [{"msg": "..."}]}`.
String? readError(dynamic body) {
  if (body is Map) {
    final detail = body['detail'];
    if (detail is String) return detail;
    if (detail is List && detail.isNotEmpty) {
      final first = detail.first;
      if (first is Map && first['msg'] is String) return first['msg'] as String;
    }
    if (body['message'] is String) return body['message'] as String;
  }
  return null;
}
