import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../utils/constants.dart';
import 'package:jwt_decode/jwt_decode.dart';
import 'api_service.dart';

class AuthService {
  final ApiService _apiService = ApiService();

  Future<Map<String, dynamic>> sendOtp(String phoneNumber) async {
    try {
      final response = await _apiService.post(
          AppConstants.initLoginEndpoint,
          {
            'phone_number': phoneNumber,
            'type': 'restaurant',
          },
          requiresAuth: false);
      return {'success': true, 'data': response};
    } catch (e) {
      final message = e.toString().replaceFirst('Exception: ', '');
      return {'success': false, 'error': message};
    }
  }

  Future<User> verifyOtpAndLogin(String phoneNumber, String otp) async {
    try {
      final response = await _apiService.post(
          AppConstants.loginEndpoint,
          {
            'phone_number': phoneNumber,
            'otp': otp,
            'type': 'restaurant',
          },
          requiresAuth: false);

      final token = response['jwt'] as String;

      await _apiService.saveToken(token);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.jwtTokenKey, token);
      await prefs.setString('phone_number', phoneNumber);

      return User(userId: phoneNumber, userName: phoneNumber, jwtToken: token);
    } catch (e) {
      throw Exception('Verification failed: ${e.toString()}');
    }
  }

  Future<void> logout() async {
    await _apiService.clearToken();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('phone_number');
  }

  Future<bool> isAuthenticated() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(AppConstants.jwtTokenKey);
    return token != null && token.isNotEmpty;
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.jwtTokenKey);
  }

  Future<bool> refreshTokenIfNeeded() async {
    final token = await _apiService.getToken();
    if (token == null) return false;

    if (!Jwt.isExpired(token)) return true;

    final response = await _apiService.refreshToken(token: token);
    if (response.success && response.data?['jwt'] != null) {
      final newToken = response.data!['jwt'];
      await _apiService.saveToken(newToken);
      return true;
    }

    return false;
  }
}
