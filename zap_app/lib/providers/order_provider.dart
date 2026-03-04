import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../models/order.dart';

class OrderProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  bool _isLoading = false;
  bool _isLoadingHistory = false;
  String? _error;
  List<Order> _activeOrders = [];
  List<Order> _completedOrders = [];
  Timer? _autoRefreshTimer;

  bool get isLoading => _isLoading;
  bool get isLoadingHistory => _isLoadingHistory;
  String? get error => _error;
  List<Order> get activeOrders => _activeOrders;
  List<Order> get completedOrders => _completedOrders;

  Future<void> fetchActiveOrders() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.getActiveOrders();

      if (response.success && response.data != null) {
        final fetched = (response.data as List)
            .map((json) => Order.fromJson(json))
            .where((o) => o.isActive)
            .toList();

        final map = <String, Order>{};
        for (final o in fetched) {
          final key = '${o.restaurantId}_${o.id}';
          map[key] = o;
        }

        _activeOrders = map.values.toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      } else {
        _error = response.error ?? 'Failed to fetch active orders';
      }
    } catch (e) {
      _error = 'Error fetching active orders: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> silentUpdateActiveOrders() async {
    try {
      final response = await _apiService.getActiveOrders();

      if (response.success && response.data != null) {
        final fetched = (response.data as List)
            .map((json) => Order.fromJson(json))
            .where((o) => o.isActive)
            .toList();

        final existingMap = <String, Order>{
          for (final o in _activeOrders) '${o.restaurantId}_${o.id}': o,
        };

        bool hasChange = false;

        for (final newOrder in fetched) {
          final key = '${newOrder.restaurantId}_${newOrder.id}';
          final oldOrder = existingMap[key];

          if (oldOrder == null) {
            existingMap[key] = newOrder;
            hasChange = true;
          } else if (oldOrder.status != newOrder.status ||
              oldOrder.totalAmount != newOrder.totalAmount ||
              (oldOrder.items.length) != (newOrder.items.length)) {
            existingMap[key] = newOrder;
            hasChange = true;
          }
        }

        final fetchedKeys = {
          for (final o in fetched) '${o.restaurantId}_${o.id}',
        };

        final keysToRemove = existingMap.keys
            .where((key) => !fetchedKeys.contains(key))
            .toList();

        if (keysToRemove.isNotEmpty) {
          hasChange = true;
        }

        if (hasChange) {
          _activeOrders = existingMap.values.toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          notifyListeners();
        }
      }
    } catch (e) {}
  }

  Future<void> fetchCompletedOrders() async {
    _isLoadingHistory = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.getCompletedOrders();

      if (response.success && response.data != null) {
        _completedOrders = (response.data as List)
            .map((json) => Order.fromJson(json))
            .toList();
      } else {
        _error = response.error ?? 'Failed to fetch order history';
      }
    } catch (e) {
      _error = 'Error fetching order history: $e';
    }

    _isLoadingHistory = false;
    notifyListeners();
  }

  Future<bool> placeOrder({
    required int restaurantId,
    required double totalAmount,
    required String deliveryAddress,
    required double deliveryLatitude,
    required double deliveryLongitude,
    required List<Map<String, dynamic>> items,
    String? notes,
  }) async {
    try {
      final response = await _apiService.placeOrder(
        restaurantId: restaurantId,
        totalAmount: totalAmount,
        deliveryAddress: deliveryAddress,
        deliveryLatitude: deliveryLatitude,
        deliveryLongitude: deliveryLongitude,
        items: items,
        notes: notes,
      );

      if (response.success) {
        await fetchActiveOrders();
        return true;
      } else {
        _error = response.error ?? 'Failed to place order';

        return false;
      }
    } catch (e) {
      _error = 'Error placing order: $e';

      return false;
    }
  }

  void startAutoRefresh({Duration interval = const Duration(seconds: 30)}) {
    _stopAutoRefresh();
    _autoRefreshTimer = Timer.periodic(interval, (_) async {
      await silentUpdateActiveOrders();
    });
  }

  void stopAutoRefresh() {
    _stopAutoRefresh();
  }

  void _stopAutoRefresh() {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = null;
  }

  Order? getActiveOrderById(int orderId, int restaurantId) {
    try {
      return _activeOrders.firstWhere(
        (order) => order.id == orderId && order.restaurantId == restaurantId,
      );
    } catch (_) {
      return null;
    }
  }

  bool get hasActiveOrders => _activeOrders.isNotEmpty;

  int get activeOrderCount => _activeOrders.length;

  void clearOrders() {
    _activeOrders = [];
    _completedOrders = [];
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _stopAutoRefresh();

    super.dispose();
  }
}
