import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/restaurant.dart';
import '../services/restaurant_service.dart';
import '../utils/constants.dart';

class RestaurantProvider with ChangeNotifier {
  final RestaurantService _restaurantService = RestaurantService();

  List<Restaurant> _restaurants = [];
  Restaurant? _selectedRestaurant;
  List<MenuCategory> _categories = [];
  Map<int, List<MenuItem>> _menuItemsByCategory = {};

  bool _isLoading = false;
  String? _errorMessage;

  Timer? _refreshTimer;

  List<Restaurant> get restaurants => _restaurants;
  Restaurant? get selectedRestaurant => _selectedRestaurant;
  List<MenuCategory> get categories => _categories;
  Map<int, List<MenuItem>> get menuItemsByCategory => _menuItemsByCategory;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  RestaurantProvider() {
    _initialize();
  }

  Future<void> _initialize() async {
    await loadRestaurants();
    await _loadSelectedRestaurant();
  }

  Future<void> _loadSelectedRestaurant() async {
    final prefs = await SharedPreferences.getInstance();
    final restaurantId = prefs.getInt(AppConstants.selectedRestaurantKey);

    if (restaurantId != null && _restaurants.isNotEmpty) {
      _selectedRestaurant = _restaurants.firstWhere(
        (r) => r.id == restaurantId,
        orElse: () => _restaurants.first,
      );

      if (_selectedRestaurant != null) {
        await loadCategories(_selectedRestaurant!.id);
      }
    } else if (_restaurants.isNotEmpty) {
      _selectedRestaurant = _restaurants.first;
      await _saveSelectedRestaurant(_selectedRestaurant!.id);
      await loadCategories(_selectedRestaurant!.id);
    }
  }

  Future<void> _saveSelectedRestaurant(int restaurantId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(AppConstants.selectedRestaurantKey, restaurantId);
  }

  void startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(
      Duration(seconds: AppConstants.menuRefreshInterval),
      (_) => refreshData(),
    );
  }

  void stopAutoRefresh() {
    _refreshTimer?.cancel();
  }

  Future<void> refreshData() async {
    if (_selectedRestaurant != null) {
      await loadCategories(_selectedRestaurant!.id, showLoading: false);
    }
  }

  Future<void> loadRestaurants() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _restaurants = await _restaurantService.getOwnerRestaurants();

      if (_restaurants.isNotEmpty && _selectedRestaurant == null) {
        _selectedRestaurant = _restaurants.first;
        await _saveSelectedRestaurant(_selectedRestaurant!.id);
      }

      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      if (kDebugMode) {
        print('Error loading restaurants: $e');
      }
    }
  }

  Future<void> loadCategories(int restaurantId,
      {bool showLoading = true}) async {
    if (showLoading) {
      _isLoading = true;
      notifyListeners();
    }

    try {
      _categories = await _restaurantService.getCategories(restaurantId);

      _menuItemsByCategory.clear();
      for (final category in _categories) {
        final items = await _restaurantService.getMenuItems(category.id);
        _menuItemsByCategory[category.id] = items;
      }

      if (showLoading) {
        _isLoading = false;
      }
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      if (showLoading) {
        _isLoading = false;
      }
      notifyListeners();
      if (kDebugMode) {
        print('Error loading categories: $e');
      }
    }
  }

  Future<void> selectRestaurant(Restaurant restaurant) async {
    _selectedRestaurant = restaurant;
    await _saveSelectedRestaurant(restaurant.id);
    await loadCategories(restaurant.id);
    notifyListeners();
  }

  Future<bool> createRestaurant({
    required String name,
    required String address,
    required String phoneNumber,
    required String type,
    required double latitude,
    required double longitude,
    required bool isOpen,
    required File imageFile,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _restaurantService.createRestaurant(
        name: name,
        address: address,
        phoneNumber: phoneNumber,
        type: type,
        latitude: latitude,
        longitude: longitude,
        isOpen: isOpen,
        imageFile: imageFile,
      );

      await loadRestaurants();

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      if (kDebugMode) {
        print('Error creating restaurant: $e');
      }
      return false;
    }
  }

  Future<bool> updateRestaurant({
    required int restaurantId,
    String? name,
    String? address,
    String? phoneNumber,
    String? type,
    double? latitude,
    double? longitude,
    bool? isOpen,
    File? imageFile,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _restaurantService.updateRestaurant(
        restaurantId: restaurantId,
        name: name,
        address: address,
        phoneNumber: phoneNumber,
        type: type,
        latitude: latitude,
        longitude: longitude,
        isOpen: isOpen,
        imageFile: imageFile,
      );

      await loadRestaurants();

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      if (kDebugMode) {
        print('Error updating restaurant: $e');
      }
      return false;
    }
  }

  Future<bool> createCategory(int restaurantId, String name) async {
    try {
      await _restaurantService.createCategory(restaurantId, name);

      await loadCategories(restaurantId);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      if (kDebugMode) {
        print('Error creating category: $e');
      }
      return false;
    }
  }

  Future<bool> deleteCategory(int categoryId) async {
    try {
      await _restaurantService.deleteCategory(categoryId);
      if (_selectedRestaurant != null) {
        await loadCategories(_selectedRestaurant!.id);
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      if (kDebugMode) {
        print('Error deleting category: $e');
      }
      return false;
    }
  }

  Future<bool> createMenuItem({
    required int restaurantId,
    required int categoryId,
    required String name,
    required String description,
    required double price,
    required bool isAvailable,
    required File imageFile,
  }) async {
    try {
      await _restaurantService.createMenuItem(
        restaurantId: restaurantId,
        categoryId: categoryId,
        name: name,
        description: description,
        price: price,
        isAvailable: isAvailable,
        imageFile: imageFile,
      );

      await loadCategories(restaurantId);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      if (kDebugMode) {
        print('Error creating menu item: $e');
      }
      return false;
    }
  }

  Future<bool> updateMenuItem({
    required int restaurantId,
    required int itemId,
    String? name,
    String? description,
    double? price,
    bool? isAvailable,
    File? imageFile,
  }) async {
    try {
      await _restaurantService.updateMenuItem(
        restaurantId: restaurantId,
        itemId: itemId,
        name: name,
        description: description,
        price: price,
        isAvailable: isAvailable,
        imageFile: imageFile,
      );

      await loadCategories(restaurantId);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      if (kDebugMode) {
        print('Error updating menu item: $e');
      }
      return false;
    }
  }

  Future<bool> deleteMenuItem(int restaurantId, int itemId) async {
    try {
      await _restaurantService.deleteMenuItem(restaurantId, itemId);

      await loadCategories(restaurantId);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      if (kDebugMode) {
        print('Error deleting menu item: $e');
      }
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
