class Restaurant {
  final int id;
  final int ownerId;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final String phoneNumber;
  final String type;
  final bool isOpen;
  final String createdAt;
  final String? logoUrl;
  final List<MenuCategory>? categories;

  Restaurant({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.phoneNumber,
    required this.type,
    required this.isOpen,
    required this.createdAt,
    this.logoUrl,
    this.categories,
  });

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    return Restaurant(
      id: json['id'] ?? 0,
      ownerId: json['owner_id'] ?? 0,
      name: json['name'] ?? '',
      address: json['address'] ?? '',
      latitude: (json['latitude'] ?? 0).toDouble(),
      longitude: (json['longitude'] ?? 0).toDouble(),
      phoneNumber: json['phone_number'] ?? '',
      type: json['type'] ?? 'restaurant',
      isOpen: json['open'] ?? false,
      createdAt: json['created_at'] ?? '',
      logoUrl: json['logo_url'],
      categories: json['categories'] != null
          ? (json['categories'] as List)
              .map((cat) => MenuCategory.fromJson(cat))
              .toList()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'owner_id': ownerId,
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'phone_number': phoneNumber,
      'type': type,
      'open': isOpen,
      'created_at': createdAt,
      'logo_url': logoUrl,
      'categories': categories?.map((cat) => cat.toJson()).toList(),
    };
  }

  Restaurant copyWith({
    int? id,
    int? ownerId,
    String? name,
    String? address,
    double? latitude,
    double? longitude,
    String? phoneNumber,
    String? type,
    bool? isOpen,
    String? createdAt,
    String? logoUrl,
    List<MenuCategory>? categories,
  }) {
    return Restaurant(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      type: type ?? this.type,
      isOpen: isOpen ?? this.isOpen,
      createdAt: createdAt ?? this.createdAt,
      logoUrl: logoUrl ?? this.logoUrl,
      categories: categories ?? this.categories,
    );
  }
}

class MenuCategory {
  final int id;
  final int restaurantId;
  final String name;
  final List<MenuItem>? items;

  MenuCategory({
    required this.id,
    required this.restaurantId,
    required this.name,
    this.items,
  });

  factory MenuCategory.fromJson(Map<String, dynamic> json) {
    return MenuCategory(
      id: json['id'] ?? 0,
      restaurantId: json['restaurant_id'] ?? 0,
      name: json['name'] ?? '',
      items: json['items'] != null
          ? (json['items'] as List)
              .map((item) => MenuItem.fromJson(item))
              .toList()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'restaurant_id': restaurantId,
      'name': name,
      'items': items?.map((item) => item.toJson()).toList(),
    };
  }
}

class MenuItem {
  final int id;
  final int categoryId;
  final String name;
  final String description;
  final double price;
  final bool isAvailable;
  final String? imageUrl;

  MenuItem({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.price,
    required this.isAvailable,
    this.imageUrl,
  });

  factory MenuItem.fromJson(Map<String, dynamic> json) {
    return MenuItem(
      id: json['id'] ?? 0,
      categoryId: json['category_id'] ?? 0,
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      price: (json['price'] ?? 0).toDouble(),
      isAvailable: json['available'] ?? false,
      imageUrl: json['image_url'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category_id': categoryId,
      'name': name,
      'description': description,
      'price': price,
      'available': isAvailable,
      'image_url': imageUrl,
    };
  }

  MenuItem copyWith({
    int? id,
    int? categoryId,
    String? name,
    String? description,
    double? price,
    bool? isAvailable,
    String? imageUrl,
  }) {
    return MenuItem(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      isAvailable: isAvailable ?? this.isAvailable,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}
