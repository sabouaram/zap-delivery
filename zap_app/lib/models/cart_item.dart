import 'menu_item.dart';

class CartItem {
  final MenuItem item;
  final int restaurantId;
  final String restaurantName;
  int quantity;

  CartItem({
    required this.item,
    required this.restaurantId,
    required this.restaurantName,
    this.quantity = 1,
  });

  double get totalPrice => item.price * quantity;

  CartItem copyWith({
    MenuItem? item,
    int? restaurantId,
    String? restaurantName,
    int? quantity,
  }) {
    return CartItem(
      item: item ?? this.item,
      restaurantId: restaurantId ?? this.restaurantId,
      restaurantName: restaurantName ?? this.restaurantName,
      quantity: quantity ?? this.quantity,
    );
  }
}
