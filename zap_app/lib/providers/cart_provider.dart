import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../services/api_service.dart';
import '../models/cart_item.dart';
import '../models/menu_item.dart';

class CartProvider with ChangeNotifier {
  final List<CartItem> _items = [];
  String _instructions = '';
  static const double DELIVERY_PRICE_PER_10KM = 2.5;
  static const String _cartKey = 'cart_items';
  static const String _instructionsKey = 'cart_instructions';
  SharedPreferences? _prefs;
  final ApiService _apiService = ApiService();
  final Map<String, String> _restaurantInstructions = {};

  CartProvider() {
    _initPreferences();
  }

  Future<void> _initPreferences() async {
    _prefs = await SharedPreferences.getInstance();
    await _loadFromPreferences();
  }

  Future<void> _loadFromPreferences() async {
    try {
      final cartJson = _prefs?.getString(_cartKey);
      final instructions = _prefs?.getString(_instructionsKey);

      if (cartJson != null) {
        final List<dynamic> decoded = jsonDecode(cartJson);
        _items.clear();
        for (var item in decoded) {
          _items.add(_cartItemFromJson(item));
        }
      }

      if (instructions != null) {
        try {
          final decoded = jsonDecode(instructions);
          if (decoded is Map) {
            _restaurantInstructions.clear();
            decoded.forEach((k, v) {
              _restaurantInstructions[k.toString()] = v.toString();
            });
          } else if (decoded is String) {
            _restaurantInstructions['global'] = decoded;
          }
        } catch (e) {
          _restaurantInstructions['global'] = instructions;
        }
      }

      notifyListeners();
    } catch (e) {}
  }

  Future<void> _saveToPreferences() async {
    try {
      final cartJson = jsonEncode(
        _items.map((item) => _cartItemToJson(item)).toList(),
      );
      await _prefs?.setString(_cartKey, cartJson);
      await _prefs?.setString(
        _instructionsKey,
        jsonEncode(_restaurantInstructions),
      );
    } catch (e) {}
  }

  CartItem _cartItemFromJson(dynamic json) {
    return CartItem(
      item: MenuItem(
        id: json['item']['id'],
        categoryId: json['item']['categoryId'],
        name: json['item']['name'],
        description: json['item']['description'],
        price: (json['item']['price']).toDouble(),
        isAvailable: json['item']['isAvailable'],
        imageUrl: json['item']['imageUrl'],
      ),
      restaurantId: json['restaurantId'],
      restaurantName: json['restaurantName'],
      quantity: json['quantity'],
    );
  }

  Map<String, dynamic> _cartItemToJson(CartItem item) {
    return {
      'item': {
        'id': item.item.id,
        'categoryId': item.item.categoryId,
        'name': item.item.name,
        'description': item.item.description,
        'price': item.item.price,
        'isAvailable': item.item.isAvailable,
        'imageUrl': item.item.imageUrl,
      },
      'restaurantId': item.restaurantId,
      'restaurantName': item.restaurantName,
      'quantity': item.quantity,
    };
  }

  Future<bool?> isRestaurantClosed(int restaurantId) async {
    try {
      final response = await _apiService.isRestaurantClosed(restaurantId);

      if (response.success) {
        return response.data;
      } else {
        return null;
      }
    } catch (e) {
      return null;
    }
  }

  List<CartItem> get items => _items;
  String get instructions => _instructions;

  int get itemCount {
    return _items.fold(0, (sum, item) => sum + item.quantity);
  }

  double get subtotal {
    return _items.fold(0.0, (sum, item) => sum + item.totalPrice);
  }

  List<int> get restaurantIds {
    final ids = <int>{};
    for (var it in _items) ids.add(it.restaurantId);
    return ids.toList();
  }

  List<int> indicesForRestaurant(int restaurantId) {
    final List<int> indices = [];
    for (var i = 0; i < _items.length; i++) {
      if (_items[i].restaurantId == restaurantId) indices.add(i);
    }
    return indices;
  }

  double subtotalForRestaurant(int restaurantId) {
    return _items
        .where((it) => it.restaurantId == restaurantId)
        .fold(0.0, (sum, item) => sum + item.totalPrice);
  }

  void removeItemsForRestaurant(int restaurantId) {
    _items.removeWhere((it) => it.restaurantId == restaurantId);
    _saveToPreferences();
    notifyListeners();
  }

  int? get currentRestaurantId {
    return _items.isNotEmpty ? _items.first.restaurantId : null;
  }

  String? get currentRestaurantName {
    return _items.isNotEmpty ? _items.first.restaurantName : null;
  }

  bool isDifferentRestaurant(int restaurantId) {
    return _items.isNotEmpty && _items.first.restaurantId != restaurantId;
  }

  double calculateDeliveryPrice(double distanceKm, double ratePerKm) {
    if (distanceKm <= 0) return 0;

    double price = distanceKm * ratePerKm;
    return (price * 100).ceilToDouble() / 100.0;
  }

  double getTotal(double distanceKm, double ratePerKm) {
    return subtotal + calculateDeliveryPrice(distanceKm, ratePerKm);
  }

  void addItem({
    required MenuItem item,
    required int restaurantId,
    required String restaurantName,
  }) {
    if (!item.isAvailable) {
      return;
    }
    final existingIndex = _items.indexWhere(
      (cartItem) =>
          cartItem.item.id == item.id && cartItem.restaurantId == restaurantId,
    );

    if (existingIndex >= 0) {
      _items[existingIndex] = _items[existingIndex].copyWith(
        quantity: _items[existingIndex].quantity + 1,
      );
    } else {
      _items.add(
        CartItem(
          item: item,
          restaurantId: restaurantId,
          restaurantName: restaurantName,
          quantity: 1,
        ),
      );
    }
    _saveToPreferences();
    notifyListeners();
  }

  void updateQuantity(int index, int quantity) {
    if (index < 0 || index >= _items.length) return;

    if (quantity <= 0) {
      removeItem(index);
    } else {
      _items[index] = _items[index].copyWith(quantity: quantity);
      _saveToPreferences();
      notifyListeners();
    }
  }

  void removeItem(int index) {
    if (index < 0 || index >= _items.length) return;
    _items.removeAt(index);
    _saveToPreferences();
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    _instructions = '';
    _saveToPreferences();
    notifyListeners();
  }

  void setInstructions(String instructions) {
    _restaurantInstructions['global'] = instructions;
    _saveToPreferences();
    notifyListeners();
  }

  void setInstructionsForRestaurant(int restaurantId, String instructions) {
    _restaurantInstructions[restaurantId.toString()] = instructions;
    _saveToPreferences();
    notifyListeners();
  }

  String getInstructionsForRestaurant(int restaurantId) {
    return _restaurantInstructions[restaurantId.toString()] ??
        _restaurantInstructions['global'] ??
        '';
  }

  bool get isEmpty => _items.isEmpty;
  bool get isNotEmpty => _items.isNotEmpty;
}
