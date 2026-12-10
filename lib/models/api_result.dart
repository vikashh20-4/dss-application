/// A simple, clean result returned by every API call.
///
/// A screen or service checks [ok] first, then reads [data] when it
/// succeeded, or shows [error] when it did not.
class ApiResult {
  final bool ok; // true when the call succeeded (HTTP 2xx)
  final int statusCode; // raw HTTP status, e.g. 200, 404 (0 = no response)
  final dynamic data; // decoded JSON (a Map or a List) when ok
  final String? error; // friendly message to show when not ok

  const ApiResult({
    required this.ok,
    required this.statusCode,
    this.data,
    this.error,
  });
}
