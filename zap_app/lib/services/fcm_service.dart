import 'package:firebase_messaging/firebase_messaging.dart';
import 'api_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {}

class FCMService {
  static final FCMService _instance = FCMService._internal();
  factory FCMService() => _instance;
  FCMService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final ApiService _apiService = ApiService();

  Future<void> initialize() async {
    try {
      NotificationSettings settings = await _firebaseMessaging
          .requestPermission(
            alert: true,
            badge: true,
            sound: true,
            provisional: false,
          );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      } else {
        return;
      }

      String? token = await _firebaseMessaging.getToken();
      if (token != null) {
        await _saveTokenToBackend(token);
      }

      _firebaseMessaging.onTokenRefresh.listen((newToken) {
        _saveTokenToBackend(newToken);
      });

      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

      RemoteMessage? initialMessage = await _firebaseMessaging
          .getInitialMessage();
      if (initialMessage != null) {
        _handleNotificationTap(initialMessage);
      }
    } catch (e) {}
  }

  Future<void> _saveTokenToBackend(String token) async {
    try {
      final response = await _apiService.saveFCMToken(token);
      if (response.success) {
      } else {}
    } catch (e) {}
  }

  void _handleForegroundMessage(RemoteMessage message) {}

  void _handleNotificationTap(RemoteMessage message) {}

  Future<void> deleteToken() async {
    try {
      await _firebaseMessaging.deleteToken();
      await _apiService.deleteFCMToken();
    } catch (e) {}
  }
}
