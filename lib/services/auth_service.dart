import '../config/active_config.dart';
import '../core/network/api_headers.dart';
import '../core/network/post_request.dart';
import '../core/network/session_refresher.dart';
import '../core/session_store.dart';
import '../models/api_result.dart';

/// Auth API calls.
///
/// Each function is tiny: it picks the endpoint path from config, passes the
/// data, and calls the shared post method. It writes no HTTP code of its own.
/// Backend contract: POST /auth/login -> { access_token, token_type, status,
/// message } plus a `refresh_token` cookie, or 401 { "detail": ... }.
Future<ApiResult> login({required String email, required String password}) async {
  final result = await postRequest(
    activeConfig.api.path('login'),
    body: {'email': email, 'password': password},
  );
  await _keepSession(result);
  return result;
}

/// Creates a new account (same response shape as login).
Future<ApiResult> signup({required String email, required String password}) async {
  final result = await postRequest(
    activeConfig.api.path('signup'),
    body: {'email': email, 'password': password},
  );
  await _keepSession(result);
  return result;
}

/// Signs out: tells the backend (so the refresh token stops working) and
/// forgets the saved login on this phone.
Future<ApiResult> logout() async {
  final cookie = SessionStore.hasSession
      ? {'Cookie': 'refresh_token=${SessionStore.refreshToken}'}
      : null;
  final result = await postRequest(
    activeConfig.api.path('logout'),
    extraHeaders: cookie,
  );
  await SessionStore.clear();
  return result;
}

/// Runs when the app starts. Returns true if the user is still signed in.
///
/// If a login was saved, we quietly swap the refresh token for a new access
/// token. If the phone is offline we still let the user in (the saved login
/// may be fine); if the backend rejects it, we ask them to sign in again.
Future<bool> restoreSession() async {
  await SessionStore.load();
  if (!SessionStore.hasSession) return false;

  final outcome = await SessionRefresher.refresh();
  if (outcome == RefreshOutcome.rejected) {
    await SessionStore.clear();
    return false;
  }
  return true;
}

/// After a good login/signup, remember the access token on the phone.
/// (The refresh cookie is saved by the shared sender.)
Future<void> _keepSession(ApiResult result) async {
  if (!result.ok || result.data is! Map) return;
  final token = (result.data as Map)['access_token'];
  if (token is! String) return;
  ApiHeaders.token = token;
  await SessionStore.save();
}
