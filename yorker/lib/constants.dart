// The live server. To use a local one instead:
// flutter run --dart-define=BASE_URL=http://localhost:4002
const String baseUrl = String.fromEnvironment(
  'BASE_URL',
  defaultValue: 'https://yorker-api.onrender.com',
);
