import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:zap_app/models/menu_item.dart';
import 'package:zap_app/providers/cart_provider.dart';
import 'package:zap_app/providers/restaurant_provider.dart';
import 'package:zap_app/screens/checkout_screen.dart';
import '../../models/restaurant.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class BasketScreen extends StatefulWidget {
  const BasketScreen({Key? key}) : super(key: key);

  @override
  State<BasketScreen> createState() => _BasketScreenState();
}

class _BasketScreenState extends State<BasketScreen>
    with WidgetsBindingObserver {
  late TextEditingController _instructionsController;
  Timer? _healthCheckTimer;
  Timer? _restaurantRefreshTimer;
  AppLifecycleState? _appLifecycleState;
  bool _hasNetworkError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _appLifecycleState = AppLifecycleState.resumed;
    _instructionsController = TextEditingController();
    _startHealthCheck();
    _startRestaurantRefresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appLifecycleState = state;

    switch (state) {
      case AppLifecycleState.resumed:
        _startHealthCheck();
        _startRestaurantRefresh();
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _stopHealthCheck();
        _stopRestaurantRefresh();
        break;
    }
  }

  void _startRestaurantRefresh() {
    if (_restaurantRefreshTimer != null && _restaurantRefreshTimer!.isActive)
      return;
    _restaurantRefreshTimer = Timer.periodic(const Duration(seconds: 30), (
      _,
    ) async {
      if (_appLifecycleState == AppLifecycleState.resumed && mounted) {
        final provider = Provider.of<RestaurantProvider>(
          context,
          listen: false,
        );
        await provider.silentUpdateRestaurants();
      }
    });
  }

  void _stopRestaurantRefresh() {
    _restaurantRefreshTimer?.cancel();
    _restaurantRefreshTimer = null;
  }

  void _startHealthCheck() {
    if (_healthCheckTimer != null && _healthCheckTimer!.isActive) return;

    _healthCheckTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
      if (_appLifecycleState == AppLifecycleState.resumed && mounted) {
        final isHealthy = await Helpers.checkBackendHealth();
        if (!isHealthy && mounted) {
          setState(() {
            _hasNetworkError = true;
          });
        } else if (isHealthy && _hasNetworkError && mounted) {
          setState(() {
            _hasNetworkError = false;
          });
        }
      }
    });
  }

  void _stopHealthCheck() {
    _healthCheckTimer?.cancel();
    _healthCheckTimer = null;
  }

  void _showRestaurantClosedDialog(
    BuildContext context,
    CartProvider cartProvider,
    String restaurantName,
    int restaurantId,
  ) {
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
                  const Expanded(
                    child: Text(
                      'Restaurant Closed',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              Text(
                '$restaurantName is currently closed.\n\n'
                'You can keep the items in your basket and order later.',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.border),
                        foregroundColor: AppColors.textPrimary,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('OK'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _instructionsController.dispose();
    _healthCheckTimer?.cancel();
    _restaurantRefreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Consumer2<CartProvider, RestaurantProvider>(
          builder: (context, cartProvider, restaurantProvider, _) {
            if (cartProvider.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shopping_cart_outlined,
                        size: 80,
                        color: AppColors.textHint,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Your basket is empty',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Add items from restaurants to get started',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Column(
              children: [
                if (_hasNetworkError)
                  Container(
                    margin: const EdgeInsets.all(20).copyWith(bottom: 0),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.error.withOpacity(0.3),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.wifi_off,
                          color: AppColors.error,
                          size: 20,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Cannot connect to the server. Please check your internet or try again later.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.error,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Basket',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Consumer<RestaurantProvider>(
                          builder: (context, restaurantProvider, _) {
                            String text;
                            if (cartProvider.restaurantIds.length > 1) {
                              text =
                                  'Orders: ${cartProvider.restaurantIds.length} restaurants';
                            } else {
                              final rid = cartProvider.restaurantIds.isNotEmpty
                                  ? cartProvider.restaurantIds.first
                                  : null;
                              final restaurant = rid != null
                                  ? restaurantProvider.restaurants.firstWhere(
                                      (r) => r.id == rid,
                                      orElse: () => Restaurant(
                                        id: rid,
                                        ownerId: 0,
                                        name: 'Unknown',
                                        address: '',
                                        latitude: 0,
                                        longitude: 0,
                                      ),
                                    )
                                  : null;
                              text = 'From: ${restaurant?.name ?? 'Unknown'}';
                            }
                            return Text(
                              text,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      for (final rid in cartProvider.restaurantIds) ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Consumer<RestaurantProvider>(
                                  builder: (context, restaurantProvider, _) {
                                    final restaurant = restaurantProvider
                                        .restaurants
                                        .firstWhere(
                                          (r) => r.id == rid,
                                          orElse: () => Restaurant(
                                            id: rid,
                                            ownerId: 0,
                                            name: 'Restaurant',
                                            address: '',
                                            latitude: 0,
                                            longitude: 0,
                                          ),
                                        );
                                    return Text(
                                      restaurant.name,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    );
                                  },
                                ),
                                Text(
                                  'Items: ${cartProvider.indicesForRestaurant(rid).length}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, idx) {
                              final indices = cartProvider.indicesForRestaurant(
                                rid,
                              );
                              final realIndex = indices[idx];
                              final cartItem = cartProvider.items[realIndex];
                              return _CartItemCard(
                                cartItem: cartItem,
                                index: realIndex,
                              );
                            },
                            childCount: cartProvider
                                .indicesForRestaurant(rid)
                                .length,
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: () async {
                                      final cartProvider =
                                          Provider.of<CartProvider>(
                                            context,
                                            listen: false,
                                          );
                                      final restaurantProvider =
                                          Provider.of<RestaurantProvider>(
                                            context,
                                            listen: false,
                                          );
                                      final restaurant = restaurantProvider
                                          .restaurants
                                          .firstWhere(
                                            (r) => r.id == rid,
                                            orElse: () => Restaurant(
                                              id: rid,
                                              ownerId: 0,
                                              name: 'Restaurant',
                                              address: '',
                                              latitude: 0,
                                              longitude: 0,
                                            ),
                                          );
                                      final restaurantName = restaurant.name;

                                      final indices = cartProvider
                                          .indicesForRestaurant(rid);
                                      double subtotal = 0.0;
                                      for (final idx in indices) {
                                        final cartItem =
                                            cartProvider.items[idx];
                                        MenuItem latestItem = cartItem.item;
                                        for (final category
                                            in restaurant.categories) {
                                          final found = category.items
                                              .firstWhere(
                                                (i) => i.id == cartItem.item.id,
                                                orElse: () => latestItem,
                                              );
                                          latestItem = found;
                                          break;
                                        }
                                        subtotal +=
                                            latestItem.price *
                                            cartItem.quantity;
                                      }
                                      if (subtotal < 5.0) {
                                        Helpers.showSnackBar(
                                          context,
                                          'Minimum ordered item amount should be \$5',
                                          isError: true,
                                        );
                                        return;
                                      }

                                      showDialog(
                                        context: context,
                                        barrierDismissible: false,
                                        builder: (_) => const Center(
                                          child: CircularProgressIndicator(),
                                        ),
                                      );

                                      final isClosed = await cartProvider
                                          .isRestaurantClosed(rid);

                                      Navigator.pop(context);

                                      if (isClosed == null) {
                                        Helpers.showSnackBar(
                                          context,
                                          'Failed to check restaurant status. Please try again.',
                                          isError: true,
                                        );
                                        return;
                                      }

                                      if (isClosed) {
                                        _showRestaurantClosedDialog(
                                          context,
                                          cartProvider,
                                          restaurantName,
                                          rid,
                                        );
                                        return;
                                      }

                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (context) => CheckoutScreen(
                                            restaurantId: rid,
                                            restaurantName: restaurantName,
                                          ),
                                        ),
                                      );
                                    },

                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const Text(
                                      'Proceed to Checkout',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                            ),
                          ),
                        ),
                      ],
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () {
                                  showDialog(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('Clear Basket'),
                                      content: const Text(
                                        'Are you sure you want to remove all items from your basket?',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context),
                                          child: const Text('Cancel'),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            Navigator.pop(context);
                                            cartProvider.clearCart();
                                            _instructionsController.clear();
                                            Helpers.showSnackBar(
                                              context,
                                              'Basket cleared',
                                            );
                                          },
                                          child: const Text(
                                            'Clear',
                                            style: TextStyle(
                                              color: AppColors.error,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Clear Basket'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.error,
                                  side: const BorderSide(
                                    color: AppColors.error,
                                  ),
                                  minimumSize: const Size(double.infinity, 50),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  final dynamic cartItem;
  final int index;

  const _CartItemCard({required this.cartItem, required this.index});

  @override
  Widget build(BuildContext context) {
    return Consumer2<CartProvider, RestaurantProvider>(
      builder: (context, cartProvider, restaurantProvider, _) {
        final restaurant = restaurantProvider.restaurants.firstWhere(
          (r) => r.id == cartItem.restaurantId,
          orElse: () => Restaurant(
            id: cartItem.restaurantId,
            ownerId: 0,
            name: cartItem.restaurantName,
            address: '',
            latitude: 0,
            longitude: 0,
            categories: [],
          ),
        );
        MenuItem? latestItem;
        for (final category in restaurant.categories) {
          final found = category.items.firstWhere(
            (i) => i.id == cartItem.item.id,
            orElse: () => cartItem.item,
          );
          latestItem = found;
          break;
        }
        latestItem ??= cartItem.item;
        final isAvailable = latestItem?.isAvailable ?? false;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CachedNetworkImage(
                  imageUrl: latestItem?.imageUrl ?? restaurant.logoUrl ?? '',
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    width: 80,
                    height: 80,
                    color: AppColors.surfaceLight,
                  ),
                  errorWidget: (_, __, ___) => Container(
                    width: 80,
                    height: 80,
                    color: AppColors.surfaceLight,
                    child: Helpers.getFallbackIcon(restaurant.type),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      restaurant.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      latestItem?.name ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: isAvailable
                            ? AppColors.textPrimary
                            : AppColors.textHint,
                        decoration: isAvailable
                            ? null
                            : TextDecoration.lineThrough,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      Helpers.formatPrice(latestItem?.price ?? 0.0),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    if (!isAvailable)
                      const Padding(
                        padding: EdgeInsets.only(top: 4.0),
                        child: Text(
                          'Unavailable',
                          style: TextStyle(
                            color: AppColors.error,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: isAvailable
                              ? () {
                                  if (cartItem.quantity > 1) {
                                    cartProvider.updateQuantity(
                                      index,
                                      cartItem.quantity - 1,
                                    );
                                  }
                                }
                              : null,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.border),
                              borderRadius: BorderRadius.circular(6),
                              color: AppColors.surface,
                            ),
                            child: Icon(
                              Icons.remove,
                              size: 16,
                              color: isAvailable
                                  ? AppColors.textSecondary
                                  : AppColors.textHint,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${cartItem.quantity}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: isAvailable
                              ? () {
                                  cartProvider.updateQuantity(
                                    index,
                                    cartItem.quantity + 1,
                                  );
                                }
                              : null,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.primary),
                              borderRadius: BorderRadius.circular(6),
                              color: AppColors.primary.withOpacity(0.1),
                            ),
                            child: Icon(
                              Icons.add,
                              size: 16,
                              color: isAvailable
                                  ? AppColors.primary
                                  : AppColors.textHint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () {
                  cartProvider.removeItem(index);
                  Helpers.showSnackBar(context, 'Item removed from basket');
                },
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
