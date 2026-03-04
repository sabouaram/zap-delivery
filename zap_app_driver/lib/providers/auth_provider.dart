import 'package:flutter/widgets.dart';
import '../services/auth_service.dart';
import '../services/session_manager.dart';
import '../services/fcm_service.dart';
import '../services/location_service.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier with WidgetsBindingObserver {
  final AuthService _authService = AuthService();
  final SessionManager _session = SessionManager();
  final FCMService _fcm = FCMService();
  final LocationService _location = LocationService();
  final ApiService _api = ApiService();

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _authService.isLoggedIn();
  String? get userName => _session.getUserName();
  String? get userPhone => _session.getPhoneNumber();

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
    if (state == AppLifecycleState.resumed && isLoggedIn) {
      _authService.refreshTokenIfNeeded();
    }
  }

  Future<bool> signup(String fullName, String phoneNumber) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    final res = await _authService.signup(
      fullName: fullName,
      phoneNumber: phoneNumber,
    );
    _isLoading = false;
    if (!res.success) _error = res.error;
    notifyListeners();
    return res.success;
  }

  Future<bool> sendOtp(String phoneNumber) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    final res = await _authService.sendOtp(phoneNumber: phoneNumber);
    _isLoading = false;
    if (!res.success) _error = res.error;
    notifyListeners();
    return res.success;
  }

  Future<bool> verifyOtp(String phoneNumber, String otp) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    final res = await _authService.verifyOtpAndLogin(
      phoneNumber: phoneNumber,
      otp: otp,
    );
    _isLoading = false;
    if (!res.success) {
      _error = res.error;
    } else {
      await _fcm.initialize();
    }
    notifyListeners();
    return res.success;
  }

  Future<bool> refreshToken() async {
    return await _authService.refreshTokenIfNeeded();
  }

  Future<void> logout() async {
    await _location.stopTracking();
    final pos = _location.lastPosition;
    if (pos != null) {
      await _api.setActive(false, pos.latitude, pos.longitude);
    }
    await _fcm.deleteToken();
    await _authService.logout();
    notifyListeners();
  }
}
