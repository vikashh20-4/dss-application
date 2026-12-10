/// Holds the auth token and builds the headers sent with every request.
///
/// After a successful login we set [token]; every request then includes it as
/// a Bearer token. Kept in one place so no screen builds headers by hand.
class ApiHeaders {
  ApiHeaders._();

  /// The access token from login (null when signed out).
  static String? token;

  /// The headers for a JSON request (adds Authorization when we have a token).
  static Map<String, String> build() {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }
}
