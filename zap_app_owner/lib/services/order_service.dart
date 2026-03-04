import '../models/order.dart';
import '../utils/constants.dart';
import 'api_service.dart';

class OrderService {
  final ApiService _apiService = ApiService();

  Future<List<Order>> getActiveOrders({int? restaurantId}) async {
    try {
      final queryParams = restaurantId != null
          ? {'restaurant_id': restaurantId.toString()}
          : null;

      final response = await _apiService.get(
        AppConstants.activeOrders,
        queryParams: queryParams,
      );

      if (response is List) {
        return (response).map((json) => Order.fromJson(json)).toList();
      }

      return [];
    } catch (e) {
      throw Exception('Failed to load active orders: ${e.toString()}');
    }
  }

  Future<List<Order>> getCompletedOrders({int? restaurantId}) async {
    try {
      final queryParams = restaurantId != null
          ? {'restaurant_id': restaurantId.toString()}
          : null;

      final response = await _apiService.get(
        AppConstants.completedOrders,
        queryParams: queryParams,
      );

      if (response is List) {
        return (response).map((json) => Order.fromJson(json)).toList();
      }

      return [];
    } catch (e) {
      throw Exception('Failed to load completed orders: ${e.toString()}');
    }
  }

  Future<void> updateOrderStatus(int orderId, String status) async {
    try {
      await _apiService.put(
        '${AppConstants.updateOrderStatus}/$orderId/status',
        {'status': status},
      );
    } catch (e) {
      throw Exception('Failed to update order status: ${e.toString()}');
    }
  }
}
