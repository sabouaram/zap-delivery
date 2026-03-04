import 'package:jwt_decode/jwt_decode.dart';
import '../services/api_service.dart';
import '../services/session_manager.dart';
import '../models/api_response.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final ApiService _apiService = ApiService();
  final SessionManager _sessionManager = SessionManager();

  Future<ApiResponse<Map<String, dynamic>>> signup({
    required String fullName,
    required String phoneNumber,
    double latitude = 0.0,
    double longitude = 0.0,
  }) async {
    return await _apiService.signup(
      fullName: fullName,
      phoneNumber: phoneNumber,
      latitude: latitude,
      longitude: longitude,
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> sendOtp({
    required String phoneNumber,
  }) async {
    return await _apiService.initLogin(phoneNumber: phoneNumber);
  }

  Future<bool> refreshTokenIfNeeded() async {
    final token = _sessionManager.getToken();
    if (token == null) return false;

    if (!Jwt.isExpired(token)) return true;

    final response = await _apiService.refreshToken(token: token);

    if (response.success && response.data?['jwt'] != null) {
      final newToken = response.data!['jwt'];

      final phoneNumber = _sessionManager.getPhoneNumber();
      await _sessionManager.saveToken(newToken, phoneNumber: phoneNumber);

      return true;
    }

    return false;
  }

  Future<ApiResponse<Map<String, dynamic>>> verifyOtpAndLogin({
    required String phoneNumber,
    required String otp,
  }) async {
    final response = await _apiService.login(
      phoneNumber: phoneNumber,
      otp: otp,
    );

    if (response.success && response.data?['jwt'] != null) {
      final token = response.data!['jwt'];

      try {
        await _sessionManager.saveToken(token, phoneNumber: phoneNumber);
      } catch (e) {}
    }

    return response;
  }

  bool isLoggedIn() {
    return _sessionManager.isLoggedIn();
  }

  Map<String, String>? getCurrentUser() {
    return _sessionManager.getCurrentUser();
  }

  Future<void> logout() async {
    await _sessionManager.clearSession();
  }
}
