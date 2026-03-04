import 'package:flutter/widgets.dart';
import 'package:zap_app/services/fcm_service.dart';
import '../services/auth_service.dart';
import '../services/session_manager.dart';
import '../models/api_response.dart';

class AuthProvider with ChangeNotifier, WidgetsBindingObserver {
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  String? _error;
  bool _isAuthenticated = false;
  Map<String, String?> _currentUser = {};

  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _isAuthenticated;
  Map<String, String?> get currentUser => _currentUser;

  AuthProvider() {
    _checkAuthStatus();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isAuthenticated) {
      _authService.refreshTokenIfNeeded().then((success) {
        if (success) {
          _currentUser = _authService.getCurrentUser() ?? {};
          notifyListeners();
        }
      });
    }
  }

  void _checkAuthStatus() {
    _isAuthenticated = _authService.isLoggedIn();
    if (_isAuthenticated) {
      _currentUser = _authService.getCurrentUser() ?? {};
    } else {
      _currentUser = {};
    }
    notifyListeners();
  }

  Future<ApiResponse<Map<String, dynamic>>> signup({
    required String fullName,
    required String phoneNumber,
    double latitude = 0.0,
    double longitude = 0.0,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final response = await _authService.signup(
      fullName: fullName,
      phoneNumber: phoneNumber,
      latitude: latitude,
      longitude: longitude,
    );

    _isLoading = false;
    if (!response.success) _error = response.error;
    notifyListeners();

    return response;
  }

  Future<bool> refreshSession() async {
    final success = await _authService.refreshTokenIfNeeded();
    if (!success) {
      await logout();
    } else {
      _currentUser = _authService.getCurrentUser() ?? {};
    }
    notifyListeners();
    return success;
  }

  Future<ApiResponse<Map<String, dynamic>>> sendOtp({
    required String phoneNumber,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final response = await _authService.sendOtp(phoneNumber: phoneNumber);

    _isLoading = false;
    if (!response.success) _error = response.error;
    notifyListeners();

    return response;
  }

  Future<ApiResponse<Map<String, dynamic>>> verifyOtpAndLogin({
    required String phoneNumber,
    required String otp,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final response = await _authService.verifyOtpAndLogin(
      phoneNumber: phoneNumber,
      otp: otp,
    );

    _isLoading = false;
    if (response.success) {
      await FCMService().initialize();
      _isAuthenticated = true;
      _currentUser = _authService.getCurrentUser() ?? {};
    } else {
      _error = response.error;
    }
    notifyListeners();

    return response;
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    await _authService.logout();

    try {
      final session = SessionManager();
      await session.setLocationConfirmed(false);
    } catch (_) {}

    _isAuthenticated = false;
    _currentUser = {};
    _isLoading = false;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Map<String, String?> getCurrentUser() {
    _currentUser = _authService.getCurrentUser() ?? {};
    return _currentUser;
  }
}
