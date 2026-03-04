import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:jwt_decode/jwt_decode.dart';
import 'package:owner_app/services/api_Response.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  String? _jwtToken;

  Completer<bool>? _refreshCompleter;

  Future<void> loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    _jwtToken = prefs.getString(AppConstants.jwtTokenKey);
  }

  Future<bool> _ensureFreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    _jwtToken = prefs.getString(AppConstants.jwtTokenKey);

    if (_jwtToken == null) return false;
    if (!Jwt.isExpired(_jwtToken!)) return true;
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    _refreshCompleter = Completer<bool>();
    try {
      final response = await refreshToken(token: _jwtToken!);
      if (response.success && response.data?['jwt'] != null) {
        await saveToken(response.data!['jwt']);
        _refreshCompleter!.complete(true);
        return true;
      }
      _refreshCompleter!.complete(false);
      return false;
    } catch (_) {
      _refreshCompleter!.complete(false);
      return false;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<void> saveToken(String token) async {
    _jwtToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.jwtTokenKey, token);
  }

  Future<void> clearToken() async {
    _jwtToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.jwtTokenKey);
    await prefs.remove(AppConstants.selectedRestaurantKey);
  }

  Map<String, String> _getHeaders({bool requiresAuth = true}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };

    if (requiresAuth && _jwtToken != null) {
      headers['Authorization'] = 'Bearer $_jwtToken';
    }

    return headers;
  }

  Map<String, String> _getMultipartHeaders() {
    final headers = <String, String>{};

    if (_jwtToken != null) {
      headers['Authorization'] = 'Bearer $_jwtToken';
    }

    return headers;
  }

  Future<dynamic> post(
    String endpoint,
    Map<String, dynamic> body, {
    bool requiresAuth = true,
  }) async {
    try {
      if (requiresAuth && !await _ensureFreshToken()) {
        throw ApiException('Session expired, please login again', 401);
      } else if (!requiresAuth) {
        await _ensureFreshToken();
      }

      final url = Uri.parse('${AppConstants.baseUrl}$endpoint');
      final response = await http
          .post(
            url,
            headers: _getHeaders(requiresAuth: requiresAuth),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));

      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<dynamic> get(
    String endpoint, {
    Map<String, String>? queryParams,
    bool requiresAuth = true,
  }) async {
    try {
      if (requiresAuth && !await _ensureFreshToken()) {
        throw ApiException('Session expired, please login again', 401);
      } else if (!requiresAuth) {
        await _ensureFreshToken();
      }

      var url = Uri.parse('${AppConstants.baseUrl}$endpoint');
      if (queryParams != null && queryParams.isNotEmpty) {
        url = url.replace(queryParameters: queryParams);
      }

      final response = await http
          .get(
            url,
            headers: _getHeaders(requiresAuth: requiresAuth),
          )
          .timeout(const Duration(seconds: 30));

      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<dynamic> put(
    String endpoint,
    Map<String, dynamic> body, {
    bool requiresAuth = true,
  }) async {
    try {
      if (requiresAuth && !await _ensureFreshToken()) {
        throw ApiException('Session expired, please login again', 401);
      } else if (!requiresAuth) {
        await _ensureFreshToken();
      }

      final url = Uri.parse('${AppConstants.baseUrl}$endpoint');
      final response = await http
          .put(
            url,
            headers: _getHeaders(requiresAuth: requiresAuth),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));

      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<dynamic> delete(
    String endpoint, {
    bool requiresAuth = true,
  }) async {
    try {
      if (requiresAuth && !await _ensureFreshToken()) {
        throw ApiException('Session expired, please login again', 401);
      } else if (!requiresAuth) {
        await _ensureFreshToken();
      }

      final url = Uri.parse('${AppConstants.baseUrl}$endpoint');
      final response = await http
          .delete(
            url,
            headers: _getHeaders(requiresAuth: requiresAuth),
          )
          .timeout(const Duration(seconds: 30));

      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> refreshToken({
    required String token,
  }) async {
    try {
      final uri = Uri.parse(
        '${AppConstants.baseUrl}${AppConstants.refreshEndpoint}',
      );
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': token}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return ApiResponse(success: true, data: data);
      }
      return ApiResponse(success: false, error: 'Token refresh failed');
    } catch (e) {
      return ApiResponse(
        success: false,
        error: 'Network error while refreshing token',
      );
    }
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.jwtTokenKey);
  }

  Future<dynamic> postMultipart(
    String endpoint,
    Map<String, String> fields,
    Map<String, File> files,
  ) async {
    try {
      if (!await _ensureFreshToken()) {
        throw ApiException('Session expired, please login again', 401);
      }

      final url = Uri.parse('${AppConstants.baseUrl}$endpoint');
      final request = http.MultipartRequest('POST', url);

      request.headers.addAll(_getMultipartHeaders());
      request.fields.addAll(fields);

      for (final entry in files.entries) {
        final file = await http.MultipartFile.fromPath(
          entry.key,
          entry.value.path,
        );
        request.files.add(file);
      }

      final streamedResponse = await request.send().timeout(
            const Duration(seconds: 60),
          );
      final response = await http.Response.fromStream(streamedResponse);

      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<dynamic> putMultipart(
    String endpoint,
    Map<String, String> fields,
    Map<String, File>? files,
  ) async {
    try {
      if (!await _ensureFreshToken()) {
        throw ApiException('Session expired, please login again', 401);
      }

      final url = Uri.parse('${AppConstants.baseUrl}$endpoint');
      final request = http.MultipartRequest('PUT', url);

      request.headers.addAll(_getMultipartHeaders());
      request.fields.addAll(fields);

      if (files != null) {
        for (final entry in files.entries) {
          final file = await http.MultipartFile.fromPath(
            entry.key,
            entry.value.path,
          );
          request.files.add(file);
        }
      }

      final streamedResponse = await request.send().timeout(
            const Duration(seconds: 60),
          );
      final response = await http.Response.fromStream(streamedResponse);

      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw _handleError(e);
    }
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) {
        return {'success': true};
      }
      return jsonDecode(response.body);
    } else {
      try {
        final error = jsonDecode(response.body);
        throw ApiException(
          error['error'] ?? 'Request failed',
          response.statusCode,
        );
      } catch (e) {
        throw ApiException(
          'Request failed with status ${response.statusCode}',
          response.statusCode,
        );
      }
    }
  }

  Exception _handleError(dynamic error) {
    if (error is ApiException) {
      return error;
    } else if (error is SocketException) {
      return Exception('No internet connection');
    } else if (error.toString().contains('TimeoutException')) {
      return Exception('Request timeout. Please try again');
    } else {
      return Exception('An error occurred: ${error.toString()}');
    }
  }

  Future<Map<String, dynamic>> saveFCMToken(String token) async {
    try {
      final response = await post(
        AppConstants.saveFCMTokenEndpoint,
        {'fcm_token': token},
        requiresAuth: true,
      );
      return {'success': true, 'data': response};
    } on ApiException catch (e) {
      return {'success': false, 'error': e.message};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteFCMToken() async {
    try {
      final response = await delete(
        AppConstants.deleteFCMTokenEndpoint,
        requiresAuth: true,
      );
      return {'success': true, 'data': response};
    } on ApiException catch (e) {
      return {'success': false, 'error': e.message};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}
