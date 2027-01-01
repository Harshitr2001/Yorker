import 'package:yorker/repository/auth.local.repository.dart';
import 'package:yorker/services/api.client.dart';

class AuthRepository {
  final ApiClient _api;

  AuthRepository(this._api);

  /// Logs in, or creates the account when the username is new.
  Future<void> login(String username, String password) async {
    final data = await _api
        .post('/user/login', {'username': username, 'password': password});
    await LocalStorage.saveToken(data['accessToken']);
  }

  /// Whether the stored token still works. Throws when the server can't be
  /// reached, so that being offline never logs anyone out.
  Future<bool> hasValidSession() async {
    final token = await LocalStorage.getToken();
    if (token == null || token.isEmpty) return false;

    try {
      await _api.get('/user/me');
      return true;
    } on ApiException catch (error) {
      if (error.statusCode != 401) rethrow;
      await LocalStorage.clearToken();
      return false;
    }
  }

  Future<void> logout() => LocalStorage.clearToken();
}
