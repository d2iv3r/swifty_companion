import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';


class ApiException implements Exception {
  final String message;
  final ApiErrorType type;
  ApiException(this.message, this.type);

  @override
  String toString() => message;
}

enum ApiErrorType { network, notFound, unauthorized, server, unknown }

class FortyTwoApi {
  static const _baseUrl = 'https://api.intra.42.fr';
  static const _tokenUrl = '$_baseUrl/oauth/token';

  static const _storage =  FlutterSecureStorage();
  static const _kAccessToken = 'access_token';
  static const _kExpiresAt = 'expires_at';


  static Future<String> _getValidToken() async {
    final cachedToken = await _storage.read(key: _kAccessToken);
    final cachedExpiry = await _storage.read(key: _kExpiresAt);

    if (cachedToken != null && cachedExpiry != null) {
      final expiresAt = DateTime.tryParse(cachedExpiry);
      if (expiresAt != null &&
          DateTime.now().isBefore(expiresAt.subtract(const Duration(seconds: 30)))) {
        return cachedToken;
      }
    }

    return _requestNewToken();
  }

  static Future<String> _requestNewToken() async {
    final clientId = dotenv.env['FORTYTWO_CLIENT_ID'];
    final clientSecret = dotenv.env['FORTYTWO_CLIENT_SECRET'];

    if (clientId == null || clientSecret == null || clientId.isEmpty || clientSecret.isEmpty) {
      throw ApiException(
        'Missing API credentials. Please configure your .env file.',
        ApiErrorType.unauthorized,
      );
    }

    http.Response response;
    try {
      response = await http.post(
        Uri.parse(_tokenUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'grant_type': 'client_credentials',
          'client_id': clientId,
          'client_secret': clientSecret,
        },
      );
    } catch (_) {
      throw ApiException('Network error: unable to reach 42 API.', ApiErrorType.network);
    }

    if (response.statusCode != 200) {
      throw ApiException(
        'Failed to authenticate with 42 API (code ${response.statusCode}).',
        ApiErrorType.unauthorized,
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final token = data['access_token'] as String;
    final expiresIn = data['created_at'] != null && data['expires_in'] != null
        ? (data['expires_in'] as int)
        : 7200;

    final expiresAt = DateTime.now().add(Duration(seconds: expiresIn));

    await _storage.write(key: _kAccessToken, value: token);
    await _storage.write(key: _kExpiresAt, value: expiresAt.toIso8601String());

    return token;
  }

  static Future<dynamic> _get(String path, {bool retried = false}) async {
    final token = await _getValidToken();

    http.Response response;
    try {
      response = await http.get(
        Uri.parse('$_baseUrl$path'),
        headers: {'Authorization': 'Bearer $token'},
      );
    } catch (_) {
      throw ApiException('Network error. Check your connection.', ApiErrorType.network);
    }

    switch (response.statusCode) {
      case 200:
        return jsonDecode(utf8.decode(response.bodyBytes));
      case 401:
        if (!retried) {
          await _storage.delete(key: _kAccessToken);
          await _storage.delete(key: _kExpiresAt);
          return _get(path, retried: true);
        }
        throw ApiException('Unauthorized access to 42 API.', ApiErrorType.unauthorized);
      case 404:
        throw ApiException('Login not found.', ApiErrorType.notFound);
      case >= 500:
        throw ApiException('42 API server error (${response.statusCode}).', ApiErrorType.server);
      default:
        throw ApiException('Unexpected error (${response.statusCode}).', ApiErrorType.unknown);
    }
  }

  static Future<Map<String, dynamic>> getUser(String login) async {
    final trimmed = login.trim();
    if (trimmed.isEmpty) {
      throw ApiException('Please enter a login.', ApiErrorType.unknown);
    }
    final data = await _get('/v2/users/$trimmed');
    return data as Map<String, dynamic>;
  }

  static Future<List<dynamic>> getUsers({String? search, int page = 1, int pageSize = 30}) async {
    final query = search != null && search.isNotEmpty
        ? '&search[login]=$search'
        : '';
    final data = await _get('/v2/users?page[size]=$pageSize&page[number]=$page$query');
    return data as List<dynamic>;
  }
}
