import 'package:jwt_decode/jwt_decode.dart';
import 'api_service.dart';
import 'session_manager.dart';
import '../models/api_response.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final ApiService _api = ApiService();
  final SessionManager _session = SessionManager();

  Future<ApiResponse<Map<String, dynamic>>> signup({
    required String fullName,
    required String phoneNumber,
  }) =>
      _api.signup(fullName: fullName, phoneNumber: phoneNumber);

  Future<ApiResponse<Map<String, dynamic>>> sendOtp({
    required String phoneNumber,
  }) =>
      _api.initLogin(phoneNumber: phoneNumber);

  Future<bool> refreshTokenIfNeeded() async {
    final token = _session.getToken();
    if (token == null) return false;
    if (!Jwt.isExpired(token)) return true;
    final res = await _api.refreshToken(token: token);
    if (res.success && res.data?['jwt'] != null) {
      final phone = _session.getPhoneNumber();
      await _session.saveToken(res.data!['jwt'], phoneNumber: phone);
      return true;
    }
    return false;
  }

  Future<ApiResponse<Map<String, dynamic>>> verifyOtpAndLogin({
    required String phoneNumber,
    required String otp,
  }) async {
    final res = await _api.login(phoneNumber: phoneNumber, otp: otp);
    if (res.success && res.data?['jwt'] != null) {
      await _session.saveToken(res.data!['jwt'], phoneNumber: phoneNumber);
    }
    return res;
  }

  bool isLoggedIn() => _session.isLoggedIn();
  Map<String, String>? getCurrentUser() => _session.getCurrentUser();

  Future<void> logout() async {
    await _session.clearSession();
  }
}
