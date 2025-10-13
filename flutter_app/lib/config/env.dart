class Env {
  // Pass at build time: --dart-define=API_BASE_URL=https://<api-id>.execute-api.<region>.amazonaws.com
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
}
