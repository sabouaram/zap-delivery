class AppConstants {
  static const String baseUrl = 'http://10.66.137.207:8080';

  static const String signupEndpoint = '/auth/signup';
  static const String loginEndpoint = '/auth/login';
  static const String initLoginEndpoint = '/auth/init-login';

  static const String setLocationEndpoint = '/customer/set-location';
  static const String listNearbyEndpoint = '/customer/list-nearby';
  static const String refreshEndpoint = '/token/refresh';

  static const String checkRestaurantClosed = '/restaurants/is-closed/';

  static const String priceRate = '/price-rate';

  static const String placeOrderEndpoint = '/customer/orders/place';
  static const String getActiveOrdersEndpoint = '/customer/orders/active';
  static const String getCompletedOrdersEndpoint = '/customer/orders/completed';

  static const String addressesEndpoint = '/customer/addresses';

  static const String jwtTokenKey = 'jwt_token';
  static const String userIdKey = "user_id";
  static const String userNameKey = "full_name";
  static const String userTypeKey = "type";
  static const String userPhoneKey = "phone_number";

  static const String saveFCMTokenEndpoint = '/fcm/token';
  static const String deleteFCMTokenEndpoint = '/fcm/token';

  static const int otpLength = 6;
  static const int otpExpiryMinutes = 5;

  static const List<String> shopTypes = [
    'restaurant',
    'grocery',
    'pharmacy',
    'tobacco',
    'drinks',
    'bakery',
    'butchery',
  ];

  static const String accountTypeCustomer = 'customer';
}
