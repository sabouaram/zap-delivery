class OrderItem {
  final int id;
  final int menuItemId;
  final String name;
  final int quantity;
  final double price;

  OrderItem({
    required this.id,
    required this.menuItemId,
    required this.name,
    required this.quantity,
    required this.price,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    final menuItemId = json['menu_item_id'] ?? 0;
    final priceVal = json['price'] ?? 0;
    return OrderItem(
      id: json['id'] ?? 0,
      menuItemId: menuItemId is int
          ? menuItemId
          : int.tryParse(menuItemId.toString()) ?? 0,
      name: json['name'] ?? '',
      quantity: json['quantity'] ?? 0,
      price: priceVal is double
          ? priceVal
          : (priceVal is int
                ? priceVal.toDouble()
                : double.tryParse(priceVal.toString()) ?? 0.0),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'item_id': menuItemId,
    'name': name,
    'quantity': quantity,
    'price': price,
  };
}

class Order {
  final int id;
  final int customerId;
  final int restaurantId;
  final String restaurantName;
  final String status;
  final double totalAmount;
  final String deliveryAddress;
  final double deliveryLatitude;
  final double deliveryLongitude;
  final String? notes;
  final List<OrderItem> items;
  final String createdAt;
  final double? restaurantLatitude;
  final double? restaurantLongitude;

  Order({
    required this.id,
    required this.customerId,
    required this.restaurantId,
    required this.restaurantName,
    required this.status,
    required this.totalAmount,
    required this.deliveryAddress,
    required this.deliveryLatitude,
    required this.deliveryLongitude,
    this.notes,
    List<OrderItem>? items,
    required this.createdAt,
    this.restaurantLatitude,
    this.restaurantLongitude,
  }) : items = items ?? [];

  factory Order.fromJson(Map<String, dynamic> json) {
    final totalVal = json['total_amount'] ?? 0;

    List<OrderItem> orderItems = [];
    if (json['items'] != null && json['items'] is List) {
      try {
        orderItems = (json['items'] as List)
            .map((item) => OrderItem.fromJson(item))
            .toList();
      } catch (e) {}
    }

    return Order(
      id: json['id'] ?? 0,
      customerId: json['customer_id'] ?? 0,
      restaurantId: json['restaurant_id'] ?? 0,
      restaurantName: json['restaurant']?['name'] ?? '',
      status: json['status'] ?? 'pending',
      totalAmount: totalVal is double
          ? totalVal
          : (totalVal is int
                ? totalVal.toDouble()
                : double.tryParse(totalVal.toString()) ?? 0.0),
      deliveryAddress: json['delivery_address'] ?? '',
      deliveryLatitude: (json['delivery_latitude'] ?? 0.0).toDouble(),
      deliveryLongitude: (json['delivery_longitude'] ?? 0.0).toDouble(),
      notes: json['notes'],
      items: orderItems,
      createdAt: json['created_at'] ?? '',
      restaurantLatitude:
          (json['restaurant'] != null && json['restaurant']['latitude'] != null)
          ? (json['restaurant']['latitude'] as num).toDouble()
          : (json['restaurant_latitude'] != null
                ? (json['restaurant_latitude'] as num).toDouble()
                : null),
      restaurantLongitude:
          (json['restaurant'] != null &&
              json['restaurant']['longitude'] != null)
          ? (json['restaurant']['longitude'] as num).toDouble()
          : (json['restaurant_longitude'] != null
                ? (json['restaurant_longitude'] as num).toDouble()
                : null),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'customer_id': customerId,
    'restaurant_id': restaurantId,
    'restaurant_name': restaurantName,
    'status': status,
    'total_amount': totalAmount,
    'delivery_address': deliveryAddress,
    'delivery_latitude': deliveryLatitude,
    'delivery_longitude': deliveryLongitude,
    'notes': notes,
    'items': items.map((item) => item.toJson()).toList(),
    'created_at': createdAt,
  };

  bool get isActive =>
      status == 'pending' ||
      status == 'confirmed' ||
      status == 'preparing' ||
      status == 'ready for pickup' ||
      status == 'in delivery';

  bool get isCompleted => status == 'delivered' || status == 'cancelled';

  bool get hasItems => items.isNotEmpty;

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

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

  String get statusColor {
    switch (status) {
      case 'pending':
        return '#FFA500'; // Orange
      case 'confirmed':
        return '#4A90E2'; // Blue
      case 'preparing':
        return '#7B68EE'; // Purple
      case 'ready for pickup':
        return '#FF6347'; // Tomato Red
      case 'in delivery':
        return '#50C878'; // Green
      case 'delivered':
        return '#2ECC71'; // Light Green
      case 'cancelled':
        return '#E74C3C'; // Red
      default:
        return '#95A5A6'; // Grey
    }
  }
}
