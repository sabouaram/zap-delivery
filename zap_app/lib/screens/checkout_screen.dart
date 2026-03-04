import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:zap_app/models/cart_item.dart';
import 'package:zap_app/models/menu_item.dart';
import 'package:zap_app/models/restaurant.dart';
import 'package:zap_app/providers/restaurant_provider.dart';
import 'package:zap_app/services/api_service.dart';
import 'package:zap_app/utils/helpers.dart';
import '../../providers/cart_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/order_provider.dart';
import '../../utils/colors.dart';

class CheckoutScreen extends StatefulWidget {
  final int restaurantId;
  final String restaurantName;

  const CheckoutScreen({
    Key? key,
    required this.restaurantId,
    required this.restaurantName,
  }) : super(key: key);

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  Timer? _restaurantRefreshTimer;
  late TextEditingController _notesController;
  bool _isPlacing = false;
  String? _orderError;
  double _priceRate = 0.25;

  void _startRestaurantRefresh() {
    _restaurantRefreshTimer = Timer.periodic(const Duration(seconds: 30), (
      _,
    ) async {
      if (mounted) {
        final provider = Provider.of<RestaurantProvider>(
          context,
          listen: false,
        );
        await provider.silentUpdateRestaurants();
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController();
    _startRestaurantRefresh();

    ApiService()
        .getPriceRate()
        .then((rate) {
          if (!mounted) return;
          setState(() => _priceRate = rate);
        })
        .catchError((error, stack) {});
  }

  @override
  void dispose() {
    _notesController.dispose();
    _restaurantRefreshTimer?.cancel();
    super.dispose();
  }

  void _showRestaurantClosedDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: AppColors.surface,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.store_mall_directory_outlined,
                      color: AppColors.warning,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Restaurant Closed',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                '${widget.restaurantName} is currently closed.\n\n'
                'You can keep the items in your basket and order later.',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _placeOrder() async {
    final isClosed = await Provider.of<CartProvider>(
      context,
      listen: false,
    ).isRestaurantClosed(widget.restaurantId);

    if (isClosed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to check restaurant status. Try again.'),
        ),
      );
      return;
    }

    if (isClosed) {
      _showRestaurantClosedDialog(context);
      return;
    }

    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final locationProvider = Provider.of<LocationProvider>(
      context,
      listen: false,
    );
    final orderProvider = Provider.of<OrderProvider>(context, listen: false);
    final restaurantProvider = Provider.of<RestaurantProvider>(
      context,
      listen: false,
    );

    if (cartProvider.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Your cart is empty')));
      return;
    }

    if (locationProvider.latitude == null ||
        locationProvider.longitude == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Location is required')));
      return;
    }

    setState(() {
      _isPlacing = true;
      _orderError = null;
    });

    final restaurantList = restaurantProvider.restaurants
        .where((r) => r.id == widget.restaurantId)
        .toList();
    if (restaurantList.isEmpty) {
      setState(() {
        _isPlacing = false;
        _orderError = 'Restaurant not found.';
      });
      Helpers.showSnackBar(context, 'Restaurant not found.', isError: true);
      return;
    }

    final restaurant = restaurantList.first;

    final restaurantItems = cartProvider.items
        .where((item) => item.restaurantId == widget.restaurantId)
        .map((cartItem) {
          MenuItem? latestItem;

          for (final category in restaurant.categories) {
            try {
              latestItem = category.items.firstWhere(
                (i) => i.id == cartItem.item.id,
              );
              break;
            } catch (_) {
              continue;
            }
          }

          final itemToUse = latestItem ?? cartItem.item;

          return CartItem(
            item: itemToUse,
            restaurantId: cartItem.restaurantId,
            restaurantName: cartItem.restaurantName,
            quantity: cartItem.quantity,
          );
        })
        .where((item) => item.item.isAvailable)
        .toList();

    if (restaurantItems.isEmpty) {
      setState(() {
        _isPlacing = false;
        _orderError = 'All items are unavailable or removed.';
      });
      Helpers.showSnackBar(
        context,
        'All items are unavailable or removed.',
        isError: true,
      );
      return;
    }

    final items = restaurantItems.map((cartItem) {
      return {
        'menu_item_id': cartItem.item.id,
        'quantity': cartItem.quantity,
        'price': cartItem.item.price,
        'name': cartItem.item.name,
      };
    }).toList();

    double distance = 0.0;
    if (locationProvider.latitude != null &&
        locationProvider.longitude != null) {
      distance = Helpers.distanceKm(
        restaurant.latitude,
        restaurant.longitude,
        locationProvider.latitude!,
        locationProvider.longitude!,
      );
    }

    final subtotal = restaurantItems.fold(
      0.0,
      (sum, item) => sum + item.item.price * item.quantity,
    );
    final deliveryFee = cartProvider.calculateDeliveryPrice(
      distance,
      _priceRate,
    );
    final totalAmount = subtotal + deliveryFee;

    if (subtotal < 5.0) {
      setState(() {
        _isPlacing = false;
        _orderError = 'Minimum ordered items amount should be 5\$';
      });
      Helpers.showSnackBar(
        context,
        'Minimum ordered item amount should be 5\$',
        isError: true,
      );
      return;
    }

    final rawNotes = _notesController.text.trim();
    final notesToSend = rawNotes.isEmpty
        ? null
        : rawNotes.substring(0, min(150, rawNotes.length));

    final success = await orderProvider.placeOrder(
      restaurantId: widget.restaurantId,
      totalAmount: totalAmount,
      deliveryAddress: locationProvider.currentAddress,
      deliveryLatitude: locationProvider.latitude!,
      deliveryLongitude: locationProvider.longitude!,
      items: items,
      notes: notesToSend,
    );

    setState(() => _isPlacing = false);

    if (mounted) {
      if (success) {
        cartProvider.removeItemsForRestaurant(widget.restaurantId);
        Helpers.showSnackBar(context, 'Order placed successfully!');

        Navigator.of(context).popUntil((route) => route.isFirst);

        Future.microtask(() {
          Navigator.of(context).pushReplacementNamed('/home', arguments: 2);
        });
      } else {
        setState(() => _orderError = orderProvider.error);
        Helpers.showSnackBar(
          context,
          _orderError ?? 'Failed to place order',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.of(context).pop(false);
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Checkout'),
          elevation: 1,
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          centerTitle: true,
        ),
        body: Consumer3<CartProvider, RestaurantProvider, LocationProvider>(
          builder:
              (context, cartProvider, restaurantProvider, locationProvider, _) {
                final restaurantList = restaurantProvider.restaurants
                    .where((r) => r.id == widget.restaurantId)
                    .toList();
                if (restaurantList.isEmpty) {
                  return const Center(child: Text('Restaurant not found.'));
                }
                final restaurant = restaurantList.first;

                final restaurantItems = cartProvider.items
                    .where((item) => item.restaurantId == widget.restaurantId)
                    .map((cartItem) {
                      MenuItem? latestItem;

                      for (final category in restaurant.categories) {
                        try {
                          latestItem = category.items.firstWhere(
                            (i) => i.id == cartItem.item.id,
                          );
                          break;
                        } catch (_) {
                          continue;
                        }
                      }

                      final itemToUse = latestItem ?? cartItem.item;

                      return CartItem(
                        item: itemToUse,
                        restaurantId: cartItem.restaurantId,
                        restaurantName: restaurant.name,
                        quantity: cartItem.quantity,
                      );
                    })
                    .where((item) => item.item.isAvailable)
                    .toList();

                double distance = 0.0;
                if (locationProvider.latitude != null &&
                    locationProvider.longitude != null) {
                  distance = Helpers.distanceKm(
                    restaurant.latitude,
                    restaurant.longitude,
                    locationProvider.latitude!,
                    locationProvider.longitude!,
                  );
                }
                final subtotal = restaurantItems.fold(
                  0.0,
                  (sum, item) => sum + item.item.price * item.quantity,
                );
                final deliveryFee = cartProvider.calculateDeliveryPrice(
                  distance,
                  _priceRate,
                );
                final total = subtotal + deliveryFee;

                return SingleChildScrollView(
                  child: Column(
                    children: [
                      Container(
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Consumer<RestaurantProvider>(
                              builder: (context, restaurantProvider, _) {
                                final r = restaurantProvider.restaurants
                                    .firstWhere(
                                      (r) => r.id == widget.restaurantId,
                                      orElse: () => Restaurant(
                                        id: widget.restaurantId,
                                        ownerId: 0,
                                        name: widget.restaurantName,
                                        address: '',
                                        latitude: 0,
                                        longitude: 0,
                                      ),
                                    );
                                return Text(
                                  r.name,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 16),
                            ...restaurantItems.map((item) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.item.name,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.textPrimary,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            'x${item.quantity}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '\$${item.item.price.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                            const Divider(height: 16),
                            _buildPricingRow(
                              'Subtotal',
                              '\$${subtotal.toStringAsFixed(2)}',
                            ),
                            _buildPricingRow(
                              'Delivery Fee',
                              '\$${deliveryFee.toStringAsFixed(2)}',
                            ),
                            const SizedBox(height: 12),
                            Container(height: 1, color: AppColors.border),
                            const SizedBox(height: 12),
                            _buildPricingRow(
                              'Total',
                              '\$${total.toStringAsFixed(2)}',
                              isBold: true,
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Delivery to',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.location_on,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      locationProvider.currentAddress,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: AppColors.textPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Special Instructions (Optional)',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _notesController,
                              maxLines: 3,
                              maxLength: 150,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText: 'e.g., No onions, extra spicy...',
                                hintStyle: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                                filled: true,
                                fillColor: AppColors.surface,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                    color: AppColors.primary,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      if (_orderError != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.error.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.error),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: AppColors.error,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _orderError ?? '',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.error,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),

                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Icon(
                              Icons.money,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Payment: Cash on Delivery',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _isPlacing
                                ? null
                                : () async {
                                    _placeOrder();
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              disabledBackgroundColor: AppColors.primary
                                  .withOpacity(0.5),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: _isPlacing
                                ? const SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'Place Order',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                );
              },
        ),
      ),
    );
  }

  Widget _buildPricingRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 15 : 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: isBold ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isBold ? 15 : 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
