import 'package:flutter/widgets.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class AuthProvider with ChangeNotifier, WidgetsBindingObserver {
  final AuthService _authService = AuthService();

  User? _user;
  bool _isLoading = false;
  String? _errorMessage;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;

  AuthProvider() {
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _user != null) {
      _authService.refreshTokenIfNeeded();
    }
  }

  Future<Map<String, dynamic>> sendOtp(String phoneNumber) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.sendOtp(phoneNumber);
      _isLoading = false;
      notifyListeners();
      return result;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return {'success': false, 'error': _errorMessage};
    }
  }

  Future<bool> verifyOtpAndLogin(String phoneNumber, String otp) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _authService.verifyOtpAndLogin(phoneNumber, otp);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    _user = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> checkAuthentication() async {
    final isAuth = await _authService.isAuthenticated();
    if (!isAuth) return false;

    final refreshed = await _authService.refreshTokenIfNeeded();
    if (!refreshed) {
      await logout();
      return false;
    }

    final token = await _authService.getToken();
    if (token != null) {
      _user = User(userId: '', userName: '', jwtToken: token);
      notifyListeners();
    }
    return _user != null;
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
