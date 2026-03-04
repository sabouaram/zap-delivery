import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:jwt_decode/jwt_decode.dart';
import '../utils/constants.dart';
import '../services/session_manager.dart';
import '../models/api_response.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final SessionManager _sessionManager = SessionManager();

  Completer<bool>? _refreshCompleter;

  Future<bool> _ensureValidToken() async {
    final token = _sessionManager.getToken();
    if (token == null) return false;
    if (!Jwt.isExpired(token)) return true;
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    _refreshCompleter = Completer<bool>();
    try {
      final res = await refreshToken(token: token);
      if (res.success && res.data?['jwt'] != null) {
        final phone = _sessionManager.getPhoneNumber();
        await _sessionManager.saveToken(res.data!['jwt'], phoneNumber: phone);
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

  Map<String, String> _getHeaders({bool includeAuth = false}) {
    final headers = {'Content-Type': 'application/json'};

    if (includeAuth) {
      final token = _sessionManager.getToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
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

  Future<ApiResponse<Map<String, dynamic>>> signup({
    required String fullName,
    required String phoneNumber,
    double latitude = 0.0,
    double longitude = 0.0,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConstants.baseUrl}${AppConstants.signupEndpoint}'),
        headers: _getHeaders(),
        body: jsonEncode({
          'type': AppConstants.accountTypeCustomer,
          'full_name': fullName,
          'phone_number': phoneNumber,
          'latitude': latitude,
          'longitude': longitude,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 || response.statusCode == 200) {
        return ApiResponse.success(data, message: data['message']);
      } else {
        return ApiResponse.error(data['error'] ?? 'Signup failed');
      }
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> initLogin({
    required String phoneNumber,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConstants.baseUrl}${AppConstants.initLoginEndpoint}'),
        headers: _getHeaders(),
        body: jsonEncode({
          'phone_number': phoneNumber,
          'type': AppConstants.accountTypeCustomer,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return ApiResponse.success(data, message: data['success']);
      } else {
        return ApiResponse.error(data['error'] ?? 'Failed to send OTP');
      }
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> login({
    required String phoneNumber,
    required String otp,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConstants.baseUrl}${AppConstants.loginEndpoint}'),
        headers: _getHeaders(),
        body: jsonEncode({
          'phone_number': phoneNumber,
          'otp': otp,
          'type': AppConstants.accountTypeCustomer,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (data['jwt'] != null) {
          await _sessionManager.saveToken(data['jwt']);
        }
        return ApiResponse.success(data, message: data['message']);
      } else {
        return ApiResponse.error(data['error'] ?? 'Login failed');
      }
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<String>> setLocation({
    required double latitude,
    required double longitude,
  }) async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final response = await http.post(
        Uri.parse('${AppConstants.baseUrl}${AppConstants.setLocationEndpoint}'),
        headers: _getHeaders(includeAuth: true),
        body: jsonEncode({'latitude': latitude, 'longitude': longitude}),
      );

      if (response.statusCode == 200) {
        return ApiResponse.success('Location updated successfully');
      } else {
        final data = jsonDecode(response.body);
        return ApiResponse.error(data['error'] ?? 'Failed to update location');
      }
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<List<dynamic>>> getNearbyRestaurants() async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.baseUrl}${AppConstants.listNearbyEndpoint}'),
        headers: _getHeaders(includeAuth: true),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) {
          return ApiResponse.success(data);
        } else {
          return ApiResponse.success([]);
        }
      } else {
        final data = jsonDecode(response.body);
        return ApiResponse.error(
          data['error'] ?? 'Failed to fetch restaurants',
        );
      }
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<bool>> isRestaurantClosed(int restaurantId) async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final response = await http.get(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.checkRestaurantClosed}$restaurantId',
        ),
        headers: _getHeaders(includeAuth: true),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return ApiResponse.success(data['closed'] as bool);
      } else {
        final data = jsonDecode(response.body);
        return ApiResponse.error(
          data['error'] ?? 'Failed to check restaurant status',
        );
      }
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<double> getPriceRate() async {
    if (!await _ensureValidToken()) throw Exception('AUTH_EXPIRED');
    try {
      final url = '${AppConstants.baseUrl}${AppConstants.priceRate}';

      final response = await http.get(
        Uri.parse(url),
        headers: _getHeaders(includeAuth: true),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final priceRate = data['price-rate'];

        if (priceRate is num) return priceRate.toDouble();
        throw Exception('Invalid price-rate format');
      }

      throw Exception('HTTP ${response.statusCode}');
    } catch (e) {
      rethrow;
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> placeOrder({
    required int restaurantId,
    required double totalAmount,
    required String deliveryAddress,
    required double deliveryLatitude,
    required double deliveryLongitude,
    required List<Map<String, dynamic>> items,
    String? notes,
  }) async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final body = {
        'restaurant_id': restaurantId,
        'total_amount': totalAmount,
        'delivery_address': deliveryAddress,
        'delivery_latitude': deliveryLatitude,
        'delivery_longitude': deliveryLongitude,
        'notes': notes ?? '',
        'items': items,
      };

      final response = await http.post(
        Uri.parse('${AppConstants.baseUrl}${AppConstants.placeOrderEndpoint}'),
        headers: _getHeaders(includeAuth: true),
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return ApiResponse.success(data, message: 'Order placed successfully');
      } else {
        return ApiResponse.error(data['error'] ?? 'Failed to place order');
      }
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<List<dynamic>>> getActiveOrders() async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final response = await http.get(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.getActiveOrdersEndpoint}',
        ),
        headers: _getHeaders(includeAuth: true),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return ApiResponse.success(data as List<dynamic>);
      } else {
        final data = jsonDecode(response.body);
        return ApiResponse.error(
          data['error'] ?? 'Failed to fetch active orders',
        );
      }
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<List<dynamic>>> getCompletedOrders() async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final response = await http.get(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.getCompletedOrdersEndpoint}',
        ),
        headers: _getHeaders(includeAuth: true),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return ApiResponse.success(data as List<dynamic>);
      } else {
        final data = jsonDecode(response.body);
        return ApiResponse.error(
          data['error'] ?? 'Failed to fetch completed orders',
        );
      }
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<List<dynamic>>> getAddresses() async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.baseUrl}${AppConstants.addressesEndpoint}'),
        headers: _getHeaders(includeAuth: true),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return ApiResponse.success(data as List<dynamic>);
      } else {
        final data = jsonDecode(response.body);
        return ApiResponse.error(data['error'] ?? 'Failed to fetch addresses');
      }
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> getCurrentAccount() async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.baseUrl}/customer/me'),
        headers: _getHeaders(includeAuth: true),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return ApiResponse.success(data);
      } else {
        final data = jsonDecode(response.body);
        return ApiResponse.error(data['error'] ?? 'Failed to fetch account');
      }
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> createAddress({
    required String label,
    required String address,
    required double latitude,
    required double longitude,
    bool isPrimary = false,
  }) async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final body = {
        'label': label,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'is_primary': isPrimary,
      };

      final response = await http.post(
        Uri.parse('${AppConstants.baseUrl}${AppConstants.addressesEndpoint}'),
        headers: _getHeaders(includeAuth: true),
        body: jsonEncode(body),
      );

      if (response.body.isEmpty) {
        return ApiResponse.error('Empty response from server');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return ApiResponse.success(data as Map<String, dynamic>);
      } else {
        return ApiResponse.error(data['error'] ?? 'Failed to create address');
      }
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<void>> deleteAddress(int id) async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final response = await http.delete(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.addressesEndpoint}/$id',
        ),
        headers: _getHeaders(includeAuth: true),
      );

      if (response.statusCode == 204 || response.statusCode == 200) {
        return ApiResponse.success(null);
      } else {
        final data = jsonDecode(response.body);
        return ApiResponse.error(data['error'] ?? 'Failed to delete address');
      }
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<void>> saveFCMToken(String token) async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final response = await http.post(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.saveFCMTokenEndpoint}',
        ),
        headers: _getHeaders(includeAuth: true),
        body: jsonEncode({'fcm_token': token}),
      );

      if (response.statusCode == 200) {
        return ApiResponse.success(null);
      } else {
        final data = jsonDecode(response.body);
        return ApiResponse.error(data['error'] ?? 'Failed to save FCM token');
      }
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<void>> deleteFCMToken() async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final response = await http.delete(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.deleteFCMTokenEndpoint}',
        ),
        headers: _getHeaders(includeAuth: true),
      );

      if (response.statusCode == 200) {
        return ApiResponse.success(null);
      } else {
        final data = jsonDecode(response.body);
        return ApiResponse.error(data['error'] ?? 'Failed to delete FCM token');
      }
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }
}
