import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:jwt_decode/jwt_decode.dart';
import '../utils/constants.dart';
import '../models/api_response.dart';
import 'session_manager.dart';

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

  Map<String, String> _headers({bool auth = false}) {
    final h = <String, String>{'Content-Type': 'application/json'};
    if (auth) {
      final token = _sessionManager.getToken();
      if (token != null) h['Authorization'] = 'Bearer $token';
    }
    return h;
  }

  Future<ApiResponse<Map<String, dynamic>>> signup({
    required String fullName,
    required String phoneNumber,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.baseUrl}${AppConstants.signupEndpoint}'),
        headers: _headers(),
        body: jsonEncode({
          'type': AppConstants.accountTypeDriver,
          'full_name': fullName,
          'phone_number': phoneNumber,
          'latitude': 0.0,
          'longitude': 0.0,
        }),
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 201 || res.statusCode == 200) {
        return ApiResponse.success(data, message: data['message']);
      }
      return ApiResponse.error(data['error'] ?? 'Signup failed');
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> initLogin({
    required String phoneNumber,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.baseUrl}${AppConstants.initLoginEndpoint}'),
        headers: _headers(),
        body: jsonEncode({
          'phone_number': phoneNumber,
          'type': AppConstants.accountTypeDriver,
        }),
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200) {
        return ApiResponse.success(data, message: data['success']);
      }
      return ApiResponse.error(data['error'] ?? 'Failed to send OTP');
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> login({
    required String phoneNumber,
    required String otp,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.baseUrl}${AppConstants.loginEndpoint}'),
        headers: _headers(),
        body: jsonEncode({
          'phone_number': phoneNumber,
          'otp': otp,
          'type': AppConstants.accountTypeDriver,
        }),
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200) {
        if (data['jwt'] != null) {
          await _sessionManager.saveToken(
            data['jwt'],
            phoneNumber: phoneNumber,
          );
        }
        return ApiResponse.success(data, message: data['message']);
      }
      return ApiResponse.error(data['error'] ?? 'Login failed');
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> refreshToken({
    required String token,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.baseUrl}${AppConstants.refreshEndpoint}'),
        headers: _headers(),
        body: jsonEncode({'token': token}),
      );
      if (res.statusCode == 200) {
        return ApiResponse.success(jsonDecode(res.body));
      }
      return ApiResponse.error('Token refresh failed');
    } catch (e) {
      return ApiResponse.error('Network error');
    }
  }

  Future<ApiResponse<void>> updateLocation(double lat, double lng) async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final res = await http.post(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.driverLocationEndpoint}',
        ),
        headers: _headers(auth: true),
        body: jsonEncode({'latitude': lat, 'longitude': lng}),
      );
      if (res.statusCode == 200) return ApiResponse.success(null);
      final data = jsonDecode(res.body);
      return ApiResponse.error(data['error'] ?? 'Failed to update location');
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> setActive(
    bool isActive,
    double lat,
    double lng,
  ) async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final res = await http.post(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.driverActiveEndpoint}',
        ),
        headers: _headers(auth: true),
        body: jsonEncode({
          'is_active': isActive,
          'latitude': lat,
          'longitude': lng,
        }),
      );
      if (res.statusCode == 200) {
        return ApiResponse.success(jsonDecode(res.body));
      }
      final data = jsonDecode(res.body);
      return ApiResponse.error(data['error'] ?? 'Failed to update status');
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> getDriverStatus() async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final res = await http.get(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.driverStatusEndpoint}',
        ),
        headers: _headers(auth: true),
      );
      if (res.statusCode == 200) {
        return ApiResponse.success(jsonDecode(res.body));
      }
      return ApiResponse.error('Failed to get status');
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<List<dynamic>>> getAvailableOrders() async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final res = await http.get(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.driverAvailableOrdersEndpoint}',
        ),
        headers: _headers(auth: true),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return ApiResponse.success(data is List ? data : []);
      }
      return ApiResponse.error('Failed to fetch orders');
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<List<dynamic>>> getActiveOrders() async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final res = await http.get(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.driverActiveOrdersEndpoint}',
        ),
        headers: _headers(auth: true),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return ApiResponse.success(data is List ? data : []);
      }
      return ApiResponse.error('Failed to fetch orders');
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<List<dynamic>>> getCompletedOrders() async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final res = await http.get(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.driverCompletedOrdersEndpoint}',
        ),
        headers: _headers(auth: true),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return ApiResponse.success(data is List ? data : []);
      }
      return ApiResponse.error('Failed to fetch orders');
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> getOrderDetails(int orderId) async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final res = await http.get(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.driverOrderDetailEndpoint}/$orderId',
        ),
        headers: _headers(auth: true),
      );
      if (res.statusCode == 200) {
        return ApiResponse.success(jsonDecode(res.body));
      }
      return ApiResponse.error('Failed to fetch order');
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<void>> acceptOrder(int orderId) async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final res = await http.post(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.driverAcceptOrderEndpoint}/$orderId/accept',
        ),
        headers: _headers(auth: true),
      );
      if (res.statusCode == 200) return ApiResponse.success(null);
      if (res.statusCode == 409) {
        return ApiResponse.error('ORDER_ALREADY_TAKEN');
      }
      final data = jsonDecode(res.body);
      return ApiResponse.error(data['error'] ?? 'Failed to accept order');
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<void>> rejectOrder(int orderId) async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final res = await http.post(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.driverRejectOrderEndpoint}/$orderId/reject',
        ),
        headers: _headers(auth: true),
      );
      if (res.statusCode == 200) return ApiResponse.success(null);
      return ApiResponse.error('Failed to reject order');
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<void>> updateOrderStatus(
    int orderId,
    String status,
  ) async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final res = await http.put(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.driverUpdateOrderStatusEndpoint}/$orderId/status',
        ),
        headers: _headers(auth: true),
        body: jsonEncode({'status': status}),
      );
      if (res.statusCode == 200) return ApiResponse.success(null);
      final data = jsonDecode(res.body);
      return ApiResponse.error(data['error'] ?? 'Failed to update status');
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<void>> saveFCMToken(String token) async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final res = await http.post(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.saveFCMTokenEndpoint}',
        ),
        headers: _headers(auth: true),
        body: jsonEncode({'fcm_token': token}),
      );
      if (res.statusCode == 200) return ApiResponse.success(null);
      return ApiResponse.error('Failed to save FCM token');
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }

  Future<ApiResponse<void>> deleteFCMToken() async {
    if (!await _ensureValidToken()) return ApiResponse.error('AUTH_EXPIRED');
    try {
      final res = await http.delete(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.deleteFCMTokenEndpoint}',
        ),
        headers: _headers(auth: true),
      );
      if (res.statusCode == 200) return ApiResponse.success(null);
      return ApiResponse.error('Failed to delete FCM token');
    } catch (e) {
      return ApiResponse.error('Network error: $e');
    }
  }
}
