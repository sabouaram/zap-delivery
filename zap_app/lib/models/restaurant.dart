import 'package:flutter/widgets.dart';
import 'package:zap_app/models/menu_category,dart';

class Restaurant with ChangeNotifier {
  final int? id;
  final int ownerId;
  String name;
  String address;
  final double latitude;
  final double longitude;
  String? phoneNumber;
  String? type;
  bool isOpen;
  final String? createdAt;
  String? logoUrl;
  double? distanceKm;
  List<MenuCategory> categories;

  Restaurant({
    this.id,
    required this.ownerId,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.phoneNumber,
    this.type,
    this.isOpen = true,
    this.createdAt,
    this.logoUrl,
    this.distanceKm,
    this.categories = const [],
  });

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    return Restaurant(
      id: json['id'],
      ownerId: json['owner_id'] ?? 0,
      name: json['name'] ?? '',
      address: json['address'] ?? '',
      latitude: (json['latitude'] ?? 0.0).toDouble(),
      longitude: (json['longitude'] ?? 0.0).toDouble(),
      phoneNumber: json['phone_number'],
      type: json['type'],
      isOpen: json['open'] ?? true,
      createdAt: json['created_at'],
      logoUrl: json['logo_url'],
      distanceKm: json['distance_km'] != null
          ? (json['distance_km'] as num).toDouble()
          : null,
      categories:
          (json['categories'] as List<dynamic>?)
              ?.map((cat) => MenuCategory.fromJson(cat))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'owner_id': ownerId,
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      if (phoneNumber != null) 'phone_number': phoneNumber,
      if (type != null) 'type': type,
      'open': isOpen,
      if (createdAt != null) 'created_at': createdAt,
      if (logoUrl != null) 'logo_url': logoUrl,
      if (distanceKm != null) 'distance_km': distanceKm,
      'categories': categories.map((cat) => cat.toJson()).toList(),
    };
  }

  void updateFrom(Restaurant other) {
    name = other.name;
    type = other.type;
    address = other.address;
    logoUrl = other.logoUrl;
    isOpen = other.isOpen;
    distanceKm = other.distanceKm;
    phoneNumber = other.phoneNumber;

    categories = other.categories;
    notifyListeners();
  }
}
