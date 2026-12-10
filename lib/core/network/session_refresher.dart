import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../config/active_config.dart';
import '../session_store.dart';
import 'api_env.dart';
import 'api_headers.dart';

/// Why a refresh did or did not work.
enum RefreshOutcome {
  /// We have a new access token.
  refreshed,

  /// The backend said the refresh token is no longer good: sign in again.
  rejected,

  /// We could not reach the backend (offline, timeout). Try again later.
  offline,
}

/// Asks the backend for a new access token using the saved refresh token.
///
/// The backend changes the refresh token every time (the old one stops
/// working), so two refreshes must never run at once. If a refresh is already
/// running, everybody waits for that same one.
class SessionRefresher {
  SessionRefresher._();

  static Future<RefreshOutcome>? _running;

  static Future<RefreshOutcome> refresh() {
    return _running ??= _doRefresh().whenComplete(() => _running = null);
  }

  static Future<RefreshOutcome> _doRefresh() async {
    if (!SessionStore.hasSession) return RefreshOutcome.rejected;
    try {
      // The backend reads the refresh token from a cookie, so we send it as one.
      final res = await http
          .post(
            Uri.parse(ApiEnv.url(activeConfig.api.path('refresh'))),
            headers: {
              'Accept': 'application/json',
              'Cookie': 'refresh_token=${SessionStore.refreshToken}',
            },
          )
          .timeout(const Duration(seconds: 20));

      if (res.statusCode == 401 || res.statusCode == 403) {
        return RefreshOutcome.rejected;
      }
      if (res.statusCode < 200 || res.statusCode >= 300) {
        return RefreshOutcome.offline;
      }

      final body = jsonDecode(res.body);
      final newAccess = body is Map ? body['access_token'] : null;
      if (newAccess is! String) return RefreshOutcome.rejected;

      ApiHeaders.token = newAccess;
      final newRefresh = SessionStore.readRefreshCookie(res.headers['set-cookie']);
      if (newRefresh != null) SessionStore.refreshToken = newRefresh;
      await SessionStore.save();
      return RefreshOutcome.refreshed;
    } catch (_) {
      return RefreshOutcome.offline;
    }
  }
}
