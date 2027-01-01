import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:yorker/constants.dart';
import 'package:yorker/repository/auth.local.repository.dart';

/// A failed request, with a message that can be shown to the user.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Talks to the Yorker API: adds the access token, applies a timeout and turns
/// every failure into an [ApiException].
class ApiClient {
  /// Long enough for the free server to wake up, which takes about a minute.
  static const Duration _timeout = Duration(seconds: 90);

  final http.Client _http;

  ApiClient(this._http);

  Future<dynamic> get(String path) async {
    final headers = await _headers();
    return _send(() => _http.get(_uri(path), headers: headers));
  }

  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    final headers = await _headers();
    return _send(
        () => _http.post(_uri(path), headers: headers, body: jsonEncode(body)));
  }

  Uri _uri(String path) => Uri.parse('$baseUrl/api/v1$path');

  Future<Map<String, String>> _headers() async {
    final token = await LocalStorage.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(_timeout);
    } on Exception {
      throw const ApiException(
          "Can't reach Yorker. Check your connection and try again.");
    }

    dynamic body;
    try {
      body = jsonDecode(response.body);
    } on FormatException {
      body = null;
    }

    final isSuccess = response.statusCode >= 200 && response.statusCode < 300;
    if (isSuccess && body != null) return body;

    final error = body is Map ? body['error'] : null;
    throw ApiException(
      error is String ? error : 'Something went wrong. Please try again.',
      statusCode: response.statusCode,
    );
  }
}

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final apiClientProvider =
    Provider((ref) => ApiClient(ref.watch(httpClientProvider)));
