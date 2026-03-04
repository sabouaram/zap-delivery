import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/order.dart';
import '../services/order_service.dart';
import '../utils/constants.dart';

class OrderProvider with ChangeNotifier {
  final OrderService _orderService = OrderService();

  List<Order> _activeOrders = [];
  List<Order> _completedOrders = [];

  bool _isLoadingActive = false;
  bool _isLoadingCompleted = false;
  String? _errorMessage;

  Timer? _refreshTimer;
  int? _selectedRestaurantId;

  List<Order> get activeOrders => _activeOrders;
  List<Order> get completedOrders => _completedOrders;
  bool get isLoadingActive => _isLoadingActive;
  bool get isLoadingCompleted => _isLoadingCompleted;
  String? get errorMessage => _errorMessage;

  void setSelectedRestaurant(int? restaurantId) {
    _selectedRestaurantId = restaurantId;
    notifyListeners();
  }

  void startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(
      Duration(seconds: AppConstants.ordersRefreshInterval),
      (_) => refreshActiveOrders(),
    );
  }

  void stopAutoRefresh() {
    _refreshTimer?.cancel();
  }

  Future<void> refreshActiveOrders() async {
    await loadActiveOrders(showLoading: false);
  }

  Future<void> loadActiveOrders({bool showLoading = true}) async {
    if (showLoading) {
      _isLoadingActive = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      _activeOrders = await _orderService.getActiveOrders(
        restaurantId: _selectedRestaurantId,
      );

      if (showLoading) {
        _isLoadingActive = false;
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      if (showLoading) {
        _isLoadingActive = false;
      }
      notifyListeners();
    }
  }

  Future<void> loadCompletedOrders({bool showLoading = true}) async {
    if (showLoading) {
      _isLoadingCompleted = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      _completedOrders = await _orderService.getCompletedOrders(
        restaurantId: _selectedRestaurantId,
      );

      if (showLoading) {
        _isLoadingCompleted = false;
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      if (showLoading) {
        _isLoadingCompleted = false;
      }
      notifyListeners();
    }
  }

  Future<bool> updateOrderStatus(int orderId, String status) async {
    try {
      await _orderService.updateOrderStatus(orderId, status);
      await loadActiveOrders(showLoading: false);
      await loadCompletedOrders(showLoading: false);

      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    stopAutoRefresh();
    super.dispose();
  }
}
