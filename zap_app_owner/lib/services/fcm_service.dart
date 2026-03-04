import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:developer' as developer;
import 'api_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  developer.log('Background message received: ${message.messageId}');
  developer.log('Title: ${message.notification?.title}');
  developer.log('Body: ${message.notification?.body}');
  developer.log('Data: ${message.data}');
}

class FCMService {
  static final FCMService _instance = FCMService._internal();
  factory FCMService() => _instance;
  FCMService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final ApiService _apiService = ApiService();

  Future<void> initialize() async {
    try {
      NotificationSettings settings =
          await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        developer.log('FCM: User granted permission');
      } else {
        developer.log('FCM: User declined or has not accepted permission');
        return;
      }

      String? token = await _firebaseMessaging.getToken();
      if (token != null) {
        developer.log('FCM Token: $token');
        await _saveTokenToBackend(token);
      }

      _firebaseMessaging.onTokenRefresh.listen((newToken) {
        developer.log('FCM Token refreshed: $newToken');
        _saveTokenToBackend(newToken);
      });

      FirebaseMessaging.onBackgroundMessage(
          _firebaseMessagingBackgroundHandler);

      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

      RemoteMessage? initialMessage =
          await _firebaseMessaging.getInitialMessage();
      if (initialMessage != null) {
        _handleNotificationTap(initialMessage);
      }
    } catch (e) {
      developer.log('FCM initialization error: $e');
    }
  }

  Future<void> _saveTokenToBackend(String token) async {
    try {
      final response = await _apiService.saveFCMToken(token);
      if (response['success'] == true) {
        developer.log('FCM token saved to backend successfully');
      } else {
        developer.log('Failed to save FCM token: ${response['error']}');
      }
    } catch (e) {
      developer.log('Error saving FCM token: $e');
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    developer.log('Foreground message received!');
    developer.log('Title: ${message.notification?.title}');
    developer.log('Body: ${message.notification?.body}');
    developer.log('Data: ${message.data}');
  }

  void _handleNotificationTap(RemoteMessage message) {
    developer.log('Notification tapped!');
    developer.log('Data: ${message.data}');

    final type = message.data['type'];
    final screen = message.data['screen'];

    developer.log('Notification type: $type, target screen: $screen');
  }

  Future<void> deleteToken() async {
    try {
      await _firebaseMessaging.deleteToken();
      await _apiService.deleteFCMToken();
      developer.log('FCM token deleted');
    } catch (e) {
      developer.log('Error deleting FCM token: $e');
    }
  }
}
