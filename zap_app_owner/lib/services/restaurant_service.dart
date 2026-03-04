import 'dart:io';
import '../models/restaurant.dart';
import '../utils/constants.dart';
import 'api_service.dart';

class RestaurantService {
  final ApiService _apiService = ApiService();

  Future<List<Restaurant>> getOwnerRestaurants() async {
    try {
      final response = await _apiService.get(AppConstants.listOwnerRestaurants);

      if (response is List) {
        return (response)
            .map((json) => Restaurant.fromJson(json as Map<String, dynamic>))
            .toList();
      }

      return [];
    } catch (e) {
      throw Exception('Failed to load restaurants: ${e.toString()}');
    }
  }

  Future<void> createRestaurant({
    required String name,
    required String address,
    required String phoneNumber,
    required String type,
    required double latitude,
    required double longitude,
    required bool isOpen,
    required File imageFile,
  }) async {
    try {
      await _apiService.postMultipart(
        AppConstants.createRestaurant,
        {
          'name': name,
          'address': address,
          'phone_number': phoneNumber,
          'type': type,
          'latitude': latitude.toString(),
          'longitude': longitude.toString(),
          'is_open': isOpen.toString(),
        },
        {'file': imageFile},
      );
    } catch (e) {
      throw Exception('Failed to create restaurant: ${e.toString()}');
    }
  }

  Future<void> updateRestaurant({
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
    try {
      final fields = <String, String>{};

      if (name != null) fields['name'] = name;
      if (address != null) fields['address'] = address;
      if (phoneNumber != null) fields['phone_number'] = phoneNumber;
      if (type != null) fields['type'] = type;
      if (latitude != null) fields['latitude'] = latitude.toString();
      if (longitude != null) fields['longitude'] = longitude.toString();
      if (isOpen != null) fields['is_open'] = isOpen.toString();

      final files = imageFile != null ? {'file': imageFile} : null;

      await _apiService.putMultipart(
        '${AppConstants.updateRestaurant}/$restaurantId',
        fields,
        files,
      );
    } catch (e) {
      throw Exception('Failed to update restaurant: ${e.toString()}');
    }
  }

  Future<List<MenuCategory>> getCategories(int restaurantId) async {
    try {
      final response = await _apiService.get(
        '${AppConstants.getCategories}/$restaurantId',
      );

      if (response is List) {
        return (response).map((json) => MenuCategory.fromJson(json)).toList();
      }

      return [];
    } catch (e) {
      throw Exception('Failed to load categories: ${e.toString()}');
    }
  }

  Future<void> createCategory(int restaurantId, String name) async {
    try {
      await _apiService.post(
        '${AppConstants.createCategory}/$restaurantId',
        {'name': name},
      );
    } catch (e) {
      throw Exception('Failed to create category: ${e.toString()}');
    }
  }

  Future<void> deleteCategory(int categoryId) async {
    try {
      await _apiService.delete(
        '${AppConstants.deleteCategory}/$categoryId',
      );
    } catch (e) {
      throw Exception('Failed to delete category: ${e.toString()}');
    }
  }

  Future<void> deleteRestaurantMenu(int restaurantId) async {
    try {
      await _apiService.delete(
        '${AppConstants.deleteMenu}/$restaurantId',
      );
    } catch (e) {
      throw Exception('Failed to delete menu: ${e.toString()}');
    }
  }

  Future<List<MenuItem>> getMenuItems(int categoryId) async {
    try {
      final response = await _apiService.get(
        '${AppConstants.getItems}/$categoryId',
      );

      if (response is List) {
        return (response).map((json) => MenuItem.fromJson(json)).toList();
      }

      return [];
    } catch (e) {
      throw Exception('Failed to load menu items: ${e.toString()}');
    }
  }

  Future<void> createMenuItem({
    required int restaurantId,
    required int categoryId,
    required String name,
    required String description,
    required double price,
    required bool isAvailable,
    required File imageFile,
  }) async {
    try {
      await _apiService.postMultipart(
        '${AppConstants.createItem}/$restaurantId/$categoryId',
        {
          'name': name,
          'description': description,
          'price': price.toString(),
          'available': isAvailable.toString(),
        },
        {'file': imageFile},
      );
    } catch (e) {
      throw Exception('Failed to create menu item: ${e.toString()}');
    }
  }

  Future<void> updateMenuItem({
    required int restaurantId,
    required int itemId,
    String? name,
    String? description,
    double? price,
    bool? isAvailable,
    File? imageFile,
  }) async {
    try {
      final fields = <String, String>{};

      if (name != null) fields['name'] = name;
      if (description != null) fields['description'] = description;
      if (price != null) fields['price'] = price.toString();
      if (isAvailable != null) fields['available'] = isAvailable.toString();

      final files = imageFile != null ? {'file': imageFile} : null;

      await _apiService.putMultipart(
        '${AppConstants.updateItem}/$restaurantId/$itemId',
        fields,
        files,
      );
    } catch (e) {
      throw Exception('Failed to update menu item: ${e.toString()}');
    }
  }

  Future<void> deleteMenuItem(int restaurantId, int itemId) async {
    try {
      await _apiService.delete(
        '${AppConstants.deleteItem}/$restaurantId/$itemId',
      );
    } catch (e) {
      throw Exception('Failed to delete menu item: ${e.toString()}');
    }
  }
}
