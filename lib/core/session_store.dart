import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'network/api_headers.dart';

/// Keeps the user signed in between app launches.
///
/// The backend gives us two things at login:
///  - an access token (short life, sent as a Bearer header), and
///  - a refresh token (long life, sent to us as a cookie).
/// We save both in the phone's secure storage. When the app starts we use the
/// refresh token to get a fresh access token, so nobody has to sign in again.
class SessionStore {
  SessionStore._();

  static const _storage = FlutterSecureStorage();
  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';

  /// The refresh token (null when signed out).
  static String? refreshToken;

  /// True when we hold a refresh token, so a silent sign-in is possible.
  static bool get hasSession =>
      refreshToken != null && refreshToken!.isNotEmpty;

  /// Reads the saved tokens into memory. Call once when the app starts.
  static Future<void> load() async {
    try {
      ApiHeaders.token = await _storage.read(key: _accessKey);
      refreshToken = await _storage.read(key: _refreshKey);
    } catch (_) {
      // Storage unreadable: behave as signed out.
      ApiHeaders.token = null;
      refreshToken = null;
    }
  }

  /// Saves the current tokens (the ones held in memory) to secure storage.
  static Future<void> save() async {
    try {
      final access = ApiHeaders.token;
      if (access != null) await _storage.write(key: _accessKey, value: access);
      final refresh = refreshToken;
      if (refresh != null) await _storage.write(key: _refreshKey, value: refresh);
    } catch (_) {
      // Could not save: the user will just sign in again next time.
    }
  }

  /// Forgets everything (used on sign out or when the session is dead).
  static Future<void> clear() async {
    ApiHeaders.token = null;
    refreshToken = null;
    try {
      await _storage.delete(key: _accessKey);
      await _storage.delete(key: _refreshKey);
    } catch (_) {}
  }

  /// Picks the refresh token out of a `Set-Cookie` header, if it is there.
  /// Returns null when the header has no (non-empty) refresh_token cookie.
  static String? readRefreshCookie(String? setCookieHeader) {
    if (setCookieHeader == null) return null;
    final match = RegExp(r'refresh_token=([^;,\s]+)').firstMatch(setCookieHeader);
    final value = match?.group(1);
    if (value == null || value.isEmpty || value == '""') return null;
    return value;
  }
}
