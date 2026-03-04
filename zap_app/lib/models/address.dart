class Address {
  final int id;
  final int accountId;
  final String label;
  final String address;
  final double latitude;
  final double longitude;
  final bool isPrimary;
  final String createdAt;

  Address({
    required this.id,
    required this.accountId,
    required this.label,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.isPrimary,
    required this.createdAt,
  });

  factory Address.fromJson(Map<String, dynamic> json) => Address(
    id: json['id'] ?? 0,
    accountId: json['account_id'] ?? 0,
    label: json['label'] ?? '',
    address: json['address'] ?? '',
    latitude: (json['latitude'] ?? 0).toDouble(),
    longitude: (json['longitude'] ?? 0).toDouble(),
    isPrimary: json['is_primary'] ?? false,
    createdAt: json['created_at'] ?? '',
  );
}
