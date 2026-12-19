import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Lightweight HTTP client handling Bearer JWT headers and JSON error extraction.
class ApiClient {
  ApiClient({
    required String baseUrl,
    http.Client? httpClient,
    this.onUnauthorized,
  })  : _baseUrl = baseUrl,
        _client = httpClient ?? http.Client();

  String _baseUrl;
  String? _token;
  final http.Client _client;
  final void Function()? onUnauthorized;

  String get baseUrl => _baseUrl;

  void updateBaseUrl(String nextBaseUrl) {
    _baseUrl = nextBaseUrl;
  }

  void setToken(String? token) {
    _token = token;
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? queryParams,
    bool auth = true,
  }) async {
    final uri = Uri.parse('$_baseUrl$path').replace(
      queryParameters: queryParams != null && queryParams.isNotEmpty
          ? queryParams
          : null,
    );

    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    if (auth && _token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }

    late http.Response response;
    final encoded = body != null ? jsonEncode(body) : null;

    switch (method.toUpperCase()) {
      case 'GET':
        response = await _client.get(uri, headers: headers);
        break;
      case 'POST':
        response = await _client.post(uri, headers: headers, body: encoded);
        break;
      case 'PUT':
        response = await _client.put(uri, headers: headers, body: encoded);
        break;
      case 'PATCH':
        response = await _client.patch(uri, headers: headers, body: encoded);
        break;
      case 'DELETE':
        response = await _client.delete(uri, headers: headers);
        break;
      default:
        throw ApiException('Unsupported HTTP method: $method');
    }

    Map<String, dynamic>? jsonBody;
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          jsonBody = decoded;
        }
      } catch (_) {
        // Fallback if non-JSON error body returned
      }
    }

    if (response.statusCode == 401 && auth) {
      onUnauthorized?.call();
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        jsonBody?['message']?.toString() ??
            'Request failed (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    return jsonBody ?? <String, dynamic>{};
  }
}
