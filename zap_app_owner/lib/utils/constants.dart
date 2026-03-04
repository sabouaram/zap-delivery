class AppConstants {
  static const String baseUrl = 'http://10.66.137.207:8080';

  static const String loginEndpoint = '/auth/login';
  static const String initLoginEndpoint = '/auth/init-login';
  static const String refreshEndpoint = '/token/refresh';

  static const String listOwnerRestaurants = '/restaurants/list-owner';
  static const String createRestaurant = '/restaurants/new-restaurant';
  static const String updateRestaurant = '/restaurants/update-restaurant';
  static const String deleteMenu = '/restaurants/menu/delete';
  static const String createCategory = '/restaurants/menu/new-category';
  static const String deleteCategory = '/restaurants/menu/delete-category';
  static const String getCategories = '/restaurants/menu/categories';
  static const String getItems = '/restaurants/menu/items';
  static const String createItem = '/restaurants/menu/new-item';
  static const String updateItem = '/restaurants/menu/update-item';
  static const String deleteItem = '/restaurants/menu/delete-item';

  static const String activeOrders = '/restaurant/orders/active';
  static const String completedOrders = '/restaurant/orders/completed';
  static const String updateOrderStatus = '/restaurant/orders';

  static const String jwtTokenKey = 'jwt_token';
  static const String selectedRestaurantKey = 'selected_restaurant_id';

  static const String saveFCMTokenEndpoint = '/fcm/token';
  static const String deleteFCMTokenEndpoint = '/fcm/token';

  static const List<String> shopTypes = [
    'grocery',
    'pharmacy',
    'restaurant',
    'tobacco',
    'drinks',
    'bakery',
    'butchery',
  ];

  static const List<String> orderStatuses = [
    'pending',
    'confirmed',
    'preparing',
    'ready for pickup',
    'in delivery',
    'delivered',
    'cancelled',
  ];

  static const int ordersRefreshInterval = 10;
  static const int menuRefreshInterval = 60;
}
