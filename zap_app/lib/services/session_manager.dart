import 'package:jwt_decode/jwt_decode.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';

class SessionManager {
  static final SessionManager _instance = SessionManager._internal();
  factory SessionManager() => _instance;
  SessionManager._internal();

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  Future<bool> saveToken(String token, {String? phoneNumber}) async {
    if (_prefs == null) await init();

    await _prefs!.setString(AppConstants.jwtTokenKey, token);

    final claimsSaved = await saveClaimsFromJwt(token);

    if (phoneNumber != null) {
      await _prefs!.setString(AppConstants.userPhoneKey, phoneNumber);
    }

    return claimsSaved;
  }

  String? getToken() => _prefs?.getString(AppConstants.jwtTokenKey);

  Future<bool> saveClaimsFromJwt(String token) async {
    if (_prefs == null) await init();

    try {
      final Map<String, dynamic> payload = Jwt.parseJwt(token);

      final userId = payload['user_id']?.toString();
      final name = payload['full_name']?.toString();
      final type = payload['sub']?.toString();

      if (userId != null)
        await _prefs!.setString(AppConstants.userIdKey, userId);
      if (name != null) await _prefs!.setString(AppConstants.userNameKey, name);
      if (type != null) await _prefs!.setString(AppConstants.userTypeKey, type);

      return true;
    } catch (e) {
      return false;
    }
  }

  String? getUserId() => _prefs?.getString(AppConstants.userIdKey);
  String? getUserName() => _prefs?.getString(AppConstants.userNameKey);
  String? getUserType() => _prefs?.getString(AppConstants.userTypeKey);
  String? getPhoneNumber() => _prefs?.getString(AppConstants.userPhoneKey);

  bool isLoggedIn() {
    final token = getToken();
    return token != null && token.isNotEmpty;
  }

  Future<bool> clearSession() async {
    if (_prefs == null) await init();

    await _prefs!.remove(AppConstants.jwtTokenKey);
    await _prefs!.remove(AppConstants.userIdKey);
    await _prefs!.remove(AppConstants.userNameKey);
    await _prefs!.remove(AppConstants.userTypeKey);
    await _prefs!.remove(AppConstants.userPhoneKey);

    return true;
  }

  Future<bool> clearAll() async {
    if (_prefs == null) await init();
    return await _prefs!.clear();
  }

  Map<String, String>? getCurrentUser() {
    if (_prefs == null) return null;

    final userId = getUserId();
    final userName = getUserName();
    final userType = getUserType();
    final phoneNumber = getPhoneNumber() ?? '';

    if (userId == null || userName == null || userType == null) return null;

    return {
      "userId": userId,
      "userName": userName,
      "userType": userType,
      "phoneNumber": phoneNumber,
    };
  }

  Future<void> setLocationConfirmed(bool confirmed) async {
    if (_prefs == null) await init();
    await _prefs!.setBool(
      '${AppConstants.userIdKey}_location_confirmed',
      confirmed,
    );
  }

  bool isLocationConfirmed() {
    if (_prefs == null) return false;
    return _prefs!.getBool('${AppConstants.userIdKey}_location_confirmed') ??
        false;
  }
}
