/// API base URL. Override for production (e.g. https://api.yoursaas.com).
/// Default: localhost:9000 (Chrome/Linux). For Android emulator use:
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:9000
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:9000',
);
