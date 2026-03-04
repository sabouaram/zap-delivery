class OrderItem {
  final int id;
  final int menuItemId;
  final String name;
  final String description;
  final String imageUrl;
  final int quantity;
  final double price;

  OrderItem({
    required this.id,
    required this.menuItemId,
    required this.name,
    this.description = '',
    this.imageUrl = '',
    required this.quantity,
    required this.price,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['id'] ?? 0,
      menuItemId: _toInt(json['menu_item_id']),
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      imageUrl: json['image_url'] ?? '',
      quantity: json['quantity'] ?? 0,
      price: _toDouble(json['price']),
    );
  }
}

class Order {
  final int id;
  final int customerId;
  final int restaurantId;
  final String restaurantName;
  final String restaurantAddress;
  final double restaurantLatitude;
  final double restaurantLongitude;
  final String restaurantPhone;
  final int? driverId;
  final String status;
  final double totalAmount;
  final double deliveryFee;
  final double restaurantPayout;
  final String deliveryAddress;
  final double deliveryLatitude;
  final double deliveryLongitude;
  final String? notes;
  final List<OrderItem> items;
  final String createdAt;
  final String? customerName;
  final String? customerPhone;

  Order({
    required this.id,
    required this.customerId,
    required this.restaurantId,
    this.restaurantName = '',
    this.restaurantAddress = '',
    this.restaurantLatitude = 0,
    this.restaurantLongitude = 0,
    this.restaurantPhone = '',
    this.driverId,
    required this.status,
    required this.totalAmount,
    this.deliveryFee = 0,
    this.restaurantPayout = 0,
    required this.deliveryAddress,
    required this.deliveryLatitude,
    required this.deliveryLongitude,
    this.notes,
    List<OrderItem>? items,
    required this.createdAt,
    this.customerName,
    this.customerPhone,
  }) : items = items ?? [];

  factory Order.fromJson(Map<String, dynamic> json) {
    List<OrderItem> orderItems = [];
    if (json['items'] != null && json['items'] is List) {
      orderItems =
          (json['items'] as List).map((i) => OrderItem.fromJson(i)).toList();
    }

    final restaurant = json['restaurant'] as Map<String, dynamic>?;
    final customer = json['customer'] as Map<String, dynamic>?;

    return Order(
      id: json['id'] ?? 0,
      customerId: json['customer_id'] ?? 0,
      restaurantId: json['restaurant_id'] ?? 0,
      restaurantName: restaurant?['name'] ?? json['restaurant_name'] ?? '',
      restaurantAddress: restaurant?['address'] ?? '',
      restaurantLatitude: _toDouble(restaurant?['latitude']),
      restaurantLongitude: _toDouble(restaurant?['longitude']),
      restaurantPhone: restaurant?['phone_number'] ?? '',
      driverId: json['driver_id'],
      status: json['status'] ?? 'pending',
      totalAmount: _toDouble(json['total_amount']),
      deliveryFee: _toDouble(json['delivery_fee']),
      restaurantPayout: _toDouble(json['restaurant_payout']),
      deliveryAddress: json['delivery_address'] ?? '',
      deliveryLatitude: _toDouble(json['delivery_latitude']),
      deliveryLongitude: _toDouble(json['delivery_longitude']),
      notes: json['notes'],
      items: orderItems,
      createdAt: json['created_at'] ?? '',
      customerName: customer?['full_name'] ?? json['customer_name'],
      customerPhone: customer?['phone_number'] ?? json['customer_phone'],
    );
  }

  bool get isActive =>
      status == 'pending' ||
      status == 'confirmed' ||
      status == 'preparing' ||
      status == 'ready for pickup' ||
      status == 'in delivery';

  String get statusDisplay {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'confirmed':
        return 'Confirmed';
      case 'preparing':
        return 'Preparing';
      case 'ready for pickup':
        return 'Ready for Pickup';
      case 'in delivery':
        return 'In Delivery';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }
}

double _toDouble(dynamic v) {
  if (v == null) return 0.0;
  if (v is double) return v;
  if (v is int) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0.0;
}

int _toInt(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  return int.tryParse(v.toString()) ?? 0;
}
