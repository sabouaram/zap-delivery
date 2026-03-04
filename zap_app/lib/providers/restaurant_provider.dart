import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../models/restaurant.dart';

class RestaurantProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  bool _isLoading = false;
  String? _error;
  List<Restaurant> _restaurants = [];
  List<Restaurant> _filteredRestaurants = [];
  String _selectedShopType = 'all';

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Restaurant> get restaurants => _filteredRestaurants;
  String get selectedShopType => _selectedShopType;

  Future<void> fetchNearbyRestaurants() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.getNearbyRestaurants();

      if (response.success && response.data != null) {
        _restaurants = response.data!
            .map((json) => Restaurant.fromJson(json))
            .toList();
        _applyFilter();
      } else {
        _error =
            'Unable to fetch nearby restaurants. Please check your connection.';
      }
    } catch (e) {
      _error =
          'Unable to fetch nearby restaurants. Please check your internet or try again later.';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> silentUpdateRestaurants() async {
    try {
      final response = await _apiService.getNearbyRestaurants();
      if (response.success && response.data != null) {
        final updatedList = response.data!
            .map((json) => Restaurant.fromJson(json))
            .toList();

        bool hasVisibleChange = false;

        for (var updated in updatedList) {
          final index = _restaurants.indexWhere((r) => r.id == updated.id);
          if (index != -1) {
            _restaurants[index].updateFrom(updated);
            hasVisibleChange = true;
          } else {
            _restaurants.add(updated);
            hasVisibleChange = true;
          }
        }

        _restaurants.removeWhere((r) {
          final removed = updatedList.indexWhere((u) => u.id == r.id) == -1;
          if (removed) hasVisibleChange = true;
          return removed;
        });

        _applyFilter();

        if (hasVisibleChange) {
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  void filterByShopType(String shopType) {
    _selectedShopType = shopType;
    _applyFilter();
    notifyListeners();
  }

  void _applyFilter() {
    if (_selectedShopType == 'all') {
      _filteredRestaurants = List.from(_restaurants);
    } else {
      _filteredRestaurants = _restaurants
          .where(
            (restaurant) =>
                restaurant.type?.toLowerCase() ==
                _selectedShopType.toLowerCase(),
          )
          .toList();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void reset() {
    _restaurants = [];
    _filteredRestaurants = [];
    _selectedShopType = 'all';
    _error = null;
    notifyListeners();
  }
}
