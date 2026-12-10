import '../../config/active_config.dart';

/// The ONE place the full backend URL is built.
///
/// The base URL normally comes from the active app config (each app has its
/// own backend). For local development you can still override it at build/run
/// time with --dart-define, for example:
///
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
///
/// When no override is passed, the active config's backend is used.
class ApiEnv {
  ApiEnv._(); // constants holder only

  /// Optional build-time override. Empty means "use the config's base URL".
  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// The version prefix every endpoint sits under.
  static const String apiPrefix = String.fromEnvironment(
    'API_PREFIX',
    defaultValue: '/api/v1',
  );

  /// Scheme + host (+ port), no trailing slash. The --dart-define override
  /// wins; otherwise it is the active app's configured backend.
  static String get baseUrl =>
      _envBaseUrl.isNotEmpty ? _envBaseUrl : activeConfig.api.baseUrl;

  /// Builds a full URL for an endpoint path like '/auth/login'.
  static String url(String path) => '$baseUrl$apiPrefix$path';
}
