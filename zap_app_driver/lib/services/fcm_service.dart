import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'api_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {}

class FCMService {
  static final FCMService _instance = FCMService._internal();
  factory FCMService() => _instance;
  FCMService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final ApiService _api = ApiService();
  final FlutterLocalNotificationsPlugin _flnp =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  void Function(RemoteMessage)? onMessageReceived;

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus != AuthorizationStatus.authorized) {
        return;
      }

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');

      const initSettings = InitializationSettings(android: androidInit);

      await _flnp.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {},
        onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
      );

      const androidChannel = AndroidNotificationChannel(
        'orders',
        'Order Notifications',
        description: 'Notifications about new delivery orders',
        importance: Importance.max,
      );

      final androidPlatform = _flnp
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      await androidPlatform?.createNotificationChannel(androidChannel);

      String? token = await _messaging.getToken();
      if (token != null) {
        await _api.saveFCMToken(token);
      }

      _messaging.onTokenRefresh.listen((t) => _api.saveFCMToken(t));

      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      FirebaseMessaging.onMessage.listen((message) {
        _showLocalNotification(message);
        onMessageReceived?.call(message);
      });

      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        onMessageReceived?.call(message);
      });

      final initial = await _messaging.getInitialMessage();
      if (initial != null) {
        onMessageReceived?.call(initial);
      }

      _initialized = true;
    } catch (e) {}
  }

  void _showLocalNotification(RemoteMessage message) {
    const androidDetails = AndroidNotificationDetails(
      'orders',
      'Order Notifications',
      channelDescription: 'Notifications about new delivery orders',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    const details = NotificationDetails(android: androidDetails);

    _flnp.show(
      id: message.hashCode,
      title: message.notification?.title ?? 'Zap Delivery',
      body: message.notification?.body ?? 'You have a new notification',
      notificationDetails: details,
    );
  }

  Future<void> deleteToken() async {
    try {
      await _messaging.deleteToken();
      await _api.deleteFCMToken();
    } catch (_) {}
  }
}

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse notificationResponse) {}
