// Override per run: flutter run --dart-define=BASE_URL=http://<host>:4002
const String baseUrl = String.fromEnvironment(
  'BASE_URL',
  defaultValue: 'http://localhost:4002',
);
