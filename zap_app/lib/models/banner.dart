class BannerModel {
  final int id;
  final String imageUrl;
  final String? linkUrl;

  BannerModel({required this.id, required this.imageUrl, this.linkUrl});

  factory BannerModel.fromJson(Map<String, dynamic> json) {
    return BannerModel(
      id: json['id'],
      imageUrl: json['image_url'] ?? '',
      linkUrl: json['link_url'],
    );
  }
}
