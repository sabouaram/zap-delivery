class AppConstants {
  static const String baseUrl = 'http://10.66.137.207:8080';

  static const String signupEndpoint = '/auth/signup';
  static const String loginEndpoint = '/auth/login';
  static const String initLoginEndpoint = '/auth/init-login';
  static const String refreshEndpoint = '/token/refresh';

  static const String driverLocationEndpoint = '/driver/location';
  static const String driverActiveEndpoint = '/driver/active';
  static const String driverStatusEndpoint = '/driver/status';
  static const String driverAvailableOrdersEndpoint =
      '/driver/orders/available';
  static const String driverActiveOrdersEndpoint = '/driver/orders/active';
  static const String driverCompletedOrdersEndpoint =
      '/driver/orders/completed';
  static const String driverOrderDetailEndpoint = '/driver/orders';
  static const String driverAcceptOrderEndpoint = '/driver/orders';
  static const String driverRejectOrderEndpoint = '/driver/orders';
  static const String driverUpdateOrderStatusEndpoint = '/driver/orders';

  static const String saveFCMTokenEndpoint = '/fcm/token';
  static const String deleteFCMTokenEndpoint = '/fcm/token';

  static const String jwtTokenKey = 'jwt_token';
  static const String userIdKey = 'user_id';
  static const String userNameKey = 'full_name';
  static const String userTypeKey = 'type';
  static const String userPhoneKey = 'phone_number';
  static const String isDriverActiveKey = 'is_driver_active';

  static const int otpLength = 6;
  static const String accountTypeDriver = 'driver';
}
