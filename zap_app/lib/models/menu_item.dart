class MenuItem {
  final int? id;
  final int categoryId;
  final String name;
  final String description;
  final double price;
  final bool isAvailable;
  final String? imageUrl;
  final String? type;

  MenuItem({
    this.id,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.price,
    this.isAvailable = true,
    this.imageUrl,
    this.type,
  });

  factory MenuItem.fromJson(Map<String, dynamic> json) {
    return MenuItem(
      id: json['id'],
      categoryId: json['category_id'] ?? 0,
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      price: (json['price'] ?? 0.0).toDouble(),
      isAvailable: json['available'] ?? true,
      imageUrl: json['image_url'],
      type: json['type'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'category_id': categoryId,
      'name': name,
      'description': description,
      'price': price,
      'available': isAvailable,
      if (imageUrl != null) 'image_url': imageUrl,
      if (type != null) 'type': type,
    };
  }
}
