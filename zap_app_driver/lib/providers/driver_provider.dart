import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';
import '../models/order.dart';

enum AcceptResult { success, alreadyTaken, failed }

class DriverProvider extends ChangeNotifier {
  final ApiService _api = ApiService();
  final LocationService _location = LocationService();

  bool _isActive = false;
  bool _isLoading = false;
  String? _error;
  List<Order> _availableOrders = [];
  List<Order> _activeOrders = [];
  List<Order> _completedOrders = [];
  Timer? _pollTimer;

  bool get isActive => _isActive;
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Order> get availableOrders => _availableOrders;
  List<Order> get activeOrders => _activeOrders;
  List<Order> get completedOrders => _completedOrders;
  LocationService get locationService => _location;

  Future<void> initialize() async {
    try {
      final res = await _api.getDriverStatus();
      if (res.success && res.data != null) {
        _isActive = res.data!['is_active'] == true;
        if (_isActive) {
          await _location.startTracking();
          _startPolling();
          await fetchAvailableOrders();
          await fetchActiveOrders();
        }
      }
    } catch (e) {
      debugPrint('DriverProvider.initialize error: $e');
    }
    notifyListeners();
  }

  void onPushNotification() {
    if (_isActive) {
      fetchAvailableOrders();
      fetchActiveOrders();
    }
  }

  Future<bool> toggleActive() async {
    _error = null;

    final pos = await _location.getCurrentPosition();
    if (pos == null) {
      _error = 'Unable to get location. Please enable GPS and grant permission.';
      notifyListeners();
      return false;
    }

    final newState = !_isActive;
    _isLoading = true;
    notifyListeners();

    try {
      final res = await _api.setActive(newState, pos.latitude, pos.longitude);
      _isLoading = false;

      if (res.success) {
        _isActive = newState;
        if (_isActive) {
          await _location.startTracking();
          _startPolling();
          await fetchAvailableOrders();
          await fetchActiveOrders();
        } else {
          await _location.stopTracking();
          _stopPolling();
          _availableOrders = [];
          _activeOrders = [];
        }
      } else {
        _error = res.error;
      }
    } catch (e) {
      _isLoading = false;
      _error = 'Failed to update status: $e';
    }

    notifyListeners();
    return _error == null;
  }


  void _startPolling() {
    _stopPolling();
    _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      fetchAvailableOrders();
      fetchActiveOrders();
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }


  Future<void> fetchAvailableOrders() async {
    try {
      final res = await _api.getAvailableOrders();
      if (res.success && res.data != null) {
        _availableOrders = res.data!.map((j) => Order.fromJson(j)).toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> fetchActiveOrders() async {
    try {
      final res = await _api.getActiveOrders();
      if (res.success && res.data != null) {
        _activeOrders = res.data!.map((j) => Order.fromJson(j)).toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> fetchCompletedOrders() async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await _api.getCompletedOrders();
      if (res.success && res.data != null) {
        _completedOrders = res.data!.map((j) => Order.fromJson(j)).toList();
      }
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }


  Future<AcceptResult> acceptOrder(int orderId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final res = await _api.acceptOrder(orderId);
    _isLoading = false;

    if (res.success) {
      _availableOrders.removeWhere((o) => o.id == orderId);
      await fetchActiveOrders();
      notifyListeners();
      return AcceptResult.success;
    }

    if (res.error == 'ORDER_ALREADY_TAKEN') {
      _availableOrders.removeWhere((o) => o.id == orderId);
      notifyListeners();
      return AcceptResult.alreadyTaken;
    }

    _error = res.error;
    notifyListeners();
    return AcceptResult.failed;
  }

  Future<bool> rejectOrder(int orderId) async {
    try {
      final res = await _api.rejectOrder(orderId);
      if (res.success) {
        _availableOrders.removeWhere((o) => o.id == orderId);
        notifyListeners();
      }
      return res.success;
    } catch (_) {
      return false;
    }
  }

  Future<bool> markDelivered(int orderId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _api.updateOrderStatus(orderId, 'delivered');
      _isLoading = false;
      if (res.success) {
        await fetchActiveOrders();
        await fetchCompletedOrders();
      } else {
        _error = res.error;
      }
      notifyListeners();
      return res.success;
    } catch (e) {
      _isLoading = false;
      _error = 'Failed to mark delivered';
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _stopPolling();
    _location.stopTracking();
    super.dispose();
  }
}
