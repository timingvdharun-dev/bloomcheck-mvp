/// Resolves the backend API base URL across Android, iOS, and Web.
/// Defaults to the live Cloud Run deployment.
/// Override for local dev with: --dart-define=API_BASE_URL=http://localhost:8080
class ApiConfig {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static const String defaultProductionUrl =
      'https://bloomcheck-api-1074920064322.asia-south1.run.app';

  static String get baseUrl =>
      _envBaseUrl.isNotEmpty ? _envBaseUrl : defaultProductionUrl;
}
