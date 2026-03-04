class Order {
  final int id;
  final int customerId;
  final int restaurantId;
  final String status;
  final double totalAmount;
  final String deliveryAddress;
  final double deliveryLatitude;
  final double deliveryLongitude;
  final String notes;
  final String createdAt;
  final List<OrderItem>? items;
  final Restaurant? restaurant;

  Order({
    required this.id,
    required this.customerId,
    required this.restaurantId,
    required this.status,
    required this.totalAmount,
    required this.deliveryAddress,
    required this.deliveryLatitude,
    required this.deliveryLongitude,
    required this.notes,
    required this.createdAt,
    this.items,
    this.restaurant,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'] ?? 0,
      customerId: json['customer_id'] ?? 0,
      restaurantId: json['restaurant_id'] ?? 0,
      status: json['status'] ?? 'pending',
      totalAmount: (json['total_amount'] ?? 0).toDouble(),
      deliveryAddress: json['delivery_address'] ?? '',
      deliveryLatitude: (json['delivery_latitude'] ?? 0).toDouble(),
      deliveryLongitude: (json['delivery_longitude'] ?? 0).toDouble(),
      notes: json['notes'] ?? '',
      createdAt: json['created_at'] ?? '',
      items: json['items'] != null
          ? (json['items'] as List)
              .map((item) => OrderItem.fromJson(item))
              .toList()
          : null,
      restaurant: json['restaurant'] != null
          ? Restaurant.fromJson(json['restaurant'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customer_id': customerId,
      'restaurant_id': restaurantId,
      'status': status,
      'total_amount': totalAmount,
      'delivery_address': deliveryAddress,
      'delivery_latitude': deliveryLatitude,
      'delivery_longitude': deliveryLongitude,
      'notes': notes,
      'created_at': createdAt,
      'items': items?.map((item) => item.toJson()).toList(),
      'restaurant': restaurant?.toJson(),
    };
  }

  Order copyWith({
    int? id,
    int? customerId,
    int? restaurantId,
    String? status,
    double? totalAmount,
    String? deliveryAddress,
    double? deliveryLatitude,
    double? deliveryLongitude,
    String? notes,
    String? createdAt,
    List<OrderItem>? items,
    Restaurant? restaurant,
  }) {
    return Order(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      restaurantId: restaurantId ?? this.restaurantId,
      status: status ?? this.status,
      totalAmount: totalAmount ?? this.totalAmount,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      deliveryLatitude: deliveryLatitude ?? this.deliveryLatitude,
      deliveryLongitude: deliveryLongitude ?? this.deliveryLongitude,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      items: items ?? this.items,
      restaurant: restaurant ?? this.restaurant,
    );
  }
}

class OrderItem {
  final int id;
  final int orderId;
  final int menuItemId;
  final int quantity;
  final double price;
  final String name;

  OrderItem({
    required this.id,
    required this.orderId,
    required this.menuItemId,
    required this.quantity,
    required this.price,
    required this.name,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['id'] ?? 0,
      orderId: json['order_id'] ?? 0,
      menuItemId: json['menu_item_id'] ?? 0,
      quantity: json['quantity'] ?? 0,
      price: (json['price'] ?? 0).toDouble(),
      name: json['name'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'order_id': orderId,
      'menu_item_id': menuItemId,
      'quantity': quantity,
      'price': price,
      'name': name,
    };
  }
}

class Restaurant {
  final int id;
  final String name;
  final String? logoUrl;

  Restaurant({
    required this.id,
    required this.name,
    this.logoUrl,
  });

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    return Restaurant(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      logoUrl: json['logo_url'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'logo_url': logoUrl,
    };
  }
}
