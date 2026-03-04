import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  service.on('stop').listen((_) {
    service.stopSelf();
  });

  Timer.periodic(const Duration(seconds: 10), (_) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();

      final token = prefs.getString(AppConstants.jwtTokenKey);
      final isActive = prefs.getBool(AppConstants.isDriverActiveKey) ?? false;

      if (token == null || !isActive) return;

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 0,
        ),
      );

      await http.post(
        Uri.parse(
          '${AppConstants.baseUrl}${AppConstants.driverLocationEndpoint}',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'latitude': pos.latitude,
          'longitude': pos.longitude,
        }),
      );

      debugPrint('BG Location: ${pos.latitude}, ${pos.longitude}');
    } catch (e) {
      debugPrint('BG Location error: $e');
    }
  });
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  return true;
}

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  final FlutterBackgroundService _bgService = FlutterBackgroundService();
  Position? _lastPosition;
  bool _configured = false;
  bool _tracking = false;

  Position? get lastPosition => _lastPosition;
  bool get isTracking => _tracking;

  Future<void> configureBackgroundService() async {
    if (_configured) return;

    try {
      const channelId = 'driver_location';
      final flnp = FlutterLocalNotificationsPlugin();
      const channel = AndroidNotificationChannel(
        channelId,
        'Location Tracking',
        description: 'Keeps your location updated while delivering',
        importance: Importance.low,
      );
      await flnp
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);

      await _bgService.configure(
        iosConfiguration: IosConfiguration(
          autoStart: false,
          onForeground: onStart,
          onBackground: onIosBackground,
        ),
        androidConfiguration: AndroidConfiguration(
          onStart: onStart,
          isForegroundMode: true,
          autoStart: false,
          autoStartOnBoot: false,
          notificationChannelId: channelId,
          initialNotificationTitle: 'Zap Driver',
          initialNotificationContent: 'Location tracking active',
          foregroundServiceNotificationId: 888,
          foregroundServiceTypes: [AndroidForegroundType.location],
        ),
      );

      _configured = true;
      debugPrint('LocationService: background service configured');
    } catch (e) {
      debugPrint('LocationService.configure error: $e');
    }
  }

  Future<bool> checkPermissions() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return false;

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) return false;
      }
      if (perm == LocationPermission.deniedForever) return false;
      return true;
    } catch (e) {
      debugPrint('LocationService.checkPermissions error: $e');
      return false;
    }
  }

  Future<Position?> getCurrentPosition() async {
    try {
      final hasPermission = await checkPermissions();
      if (!hasPermission) return null;
      _lastPosition = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 0,
        ),
      );
      return _lastPosition;
    } catch (e) {
      debugPrint('LocationService.getCurrentPosition error: $e');
      return null;
    }
  }

  Future<void> startTracking() async {
    if (_tracking) return;

    final hasPermission = await checkPermissions();
    if (!hasPermission) {
      debugPrint('LocationService: no permission, not starting');
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.isDriverActiveKey, true);
    } catch (_) {}

    if (_configured) {
      try {
        final running = await _bgService.isRunning();
        if (!running) {
          await _bgService.startService();
        }
      } catch (e) {
        debugPrint('LocationService.startService error: $e');
      }
    }

    _tracking = true;
    debugPrint('LocationService: tracking started');
  }

  Future<void> stopTracking() async {
    _tracking = false;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.isDriverActiveKey, false);
    } catch (_) {}

    try {
      final running = await _bgService.isRunning();
      if (running) {
        _bgService.invoke('stop');
      }
    } catch (_) {}

    debugPrint('LocationService: tracking stopped');
  }
}
