import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:zap_app/models/menu_category,dart';
import 'package:zap_app/providers/restaurant_provider.dart';
import 'package:zap_app/providers/cart_provider.dart';
import 'package:zap_app/widgets/expandable_description.dart';
import '../../models/restaurant.dart';
import '../../models/menu_item.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class RestaurantDetailScreen extends StatefulWidget {
  final Restaurant restaurant;

  const RestaurantDetailScreen({Key? key, required this.restaurant})
    : super(key: key);

  @override
  State<RestaurantDetailScreen> createState() => _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends State<RestaurantDetailScreen> {
  int _selectedCategoryIndex = 0;
  late RestaurantProvider _restaurantProvider;

  @override
  void initState() {
    super.initState();

    _restaurantProvider = Provider.of<RestaurantProvider>(
      context,
      listen: false,
    );

    _restaurantProvider.addListener(_onProviderChanged);

    widget.restaurant.addListener(_onRestaurantChanged);
  }

  void _onProviderChanged() {
    final updatedRestaurant = _restaurantProvider.restaurants.firstWhere(
      (r) => r.id == widget.restaurant.id,
      orElse: () => widget.restaurant,
    );

    widget.restaurant.updateFrom(updatedRestaurant);

    _adjustSelectedIndex();
  }

  void _onRestaurantChanged() {
    if (!mounted) return;

    _adjustSelectedIndex();

    setState(() {});
  }

  void _adjustSelectedIndex() {
    final categories = widget.restaurant.categories;
    if (categories.isEmpty) {
      _selectedCategoryIndex = 0;
    } else if (_selectedCategoryIndex >= categories.length) {
      _selectedCategoryIndex = categories.length - 1;
    }
  }

  @override
  void didUpdateWidget(covariant RestaurantDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.restaurant != widget.restaurant) {
      oldWidget.restaurant.removeListener(_onRestaurantChanged);
      widget.restaurant.addListener(_onRestaurantChanged);
      _adjustSelectedIndex();
    }
  }

  @override
  void dispose() {
    _restaurantProvider.removeListener(_onProviderChanged);
    widget.restaurant.removeListener(_onRestaurantChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.restaurant.categories;
    final isOpen = widget.restaurant.isOpen;

    final currentCategory = categories.isNotEmpty
        ? categories[_selectedCategoryIndex]
        : null;
    final items = currentCategory?.items ?? [];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 240,
                pinned: true,
                backgroundColor: AppColors.primary,
                leading: IconButton(
                  icon: const CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(Icons.arrow_back, color: AppColors.textPrimary),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      CachedNetworkImage(
                        imageUrl: widget.restaurant.logoUrl ?? '',
                        fit: BoxFit.cover,
                        placeholder: (_, __) =>
                            Container(color: AppColors.surfaceLight),
                        errorWidget: (_, __, ___) => Container(
                          color: AppColors.surfaceLight,
                          child: Helpers.getFallbackIcon(
                            widget.restaurant.type,
                          ),
                        ),
                      ),
                      if (!isOpen)
                        Container(
                          color: Colors.black.withOpacity(0.5),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.error,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'CLOSED',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  color: AppColors.surface,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.restaurant.name,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isOpen
                                  ? AppColors.success.withOpacity(0.1)
                                  : AppColors.error.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isOpen
                                    ? AppColors.success
                                    : AppColors.error,
                              ),
                            ),
                            child: Text(
                              isOpen ? 'Open now' : 'Closed',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: isOpen
                                    ? AppColors.success
                                    : AppColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.restaurant.address,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),

              if (categories.isNotEmpty && isOpen)
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _CategoryTabDelegate(
                    categories: categories,
                    selectedIndex: _selectedCategoryIndex,
                    onCategorySelected: (i) {
                      setState(() => _selectedCategoryIndex = i);
                    },
                  ),
                ),

              if (!isOpen)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.schedule,
                          size: 80,
                          color: AppColors.textHint,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Restaurant is currently closed',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Please check back later',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (categories.isEmpty)
                const SliverFillRemaining(
                  child: Center(
                    child: Text(
                      'Menu not available',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else if (items.isEmpty)
                const SliverFillRemaining(
                  child: Center(
                    child: Text(
                      'No items in this category',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.all(20),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((_, index) {
                      final item = items[index];
                      return _MenuItemCard(
                        item: item,
                        restaurant: widget.restaurant,
                        isRestaurantOpen: isOpen,
                      );
                    }, childCount: items.length),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 30)),
            ],
          ),

          if (!isOpen)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(color: Colors.black.withOpacity(0.1)),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryTabDelegate extends SliverPersistentHeaderDelegate {
  final List<MenuCategory> categories;
  final int selectedIndex;
  final Function(int) onCategorySelected;

  _CategoryTabDelegate({
    required this.categories,
    required this.selectedIndex,
    required this.onCategorySelected,
  });

  String _formatName(String name) {
    return name
        .split(' ')
        .map(
          (e) => e.isNotEmpty
              ? '${e[0].toUpperCase()}${e.substring(1).toLowerCase()}'
              : '',
        )
        .join(' ');
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      height: 56,
      color: AppColors.background,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, index) {
          final isSelected = index == selectedIndex;
          return GestureDetector(
            onTap: () => onCategorySelected(index),
            child: Container(
              constraints: const BoxConstraints(minWidth: 90),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Text(
                _formatName(categories[index].name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  double get maxExtent => 56;
  @override
  double get minExtent => 56;
  @override
  bool shouldRebuild(covariant _CategoryTabDelegate oldDelegate) => true;
}

class _MenuItemCard extends StatelessWidget {
  final MenuItem item;
  final Restaurant restaurant;
  final bool isRestaurantOpen;

  const _MenuItemCard({
    required this.item,
    required this.restaurant,
    required this.isRestaurantOpen,
  });

  void _addItemToCart(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    if (!item.isAvailable) {
      Helpers.showSnackBar(context, 'This item is unavailable', isError: true);
      return;
    }
    cartProvider.addItem(
      item: item,
      restaurantId: restaurant.id ?? 0,
      restaurantName: restaurant.name,
    );
    Helpers.showSnackBar(context, '${item.name} added to basket');
  }

  @override
  Widget build(BuildContext context) {
    final isAvailable = item.isAvailable;
    return Opacity(
      opacity: isRestaurantOpen && isAvailable ? 1.0 : 0.5,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                  ),
                  child: CachedNetworkImage(
                    imageUrl: item.imageUrl ?? '',
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      width: 100,
                      height: 100,
                      color: AppColors.surfaceLight,
                    ),
                    errorWidget: (_, __, ___) => Container(
                      width: 100,
                      height: 100,
                      color: AppColors.surfaceLight,
                      child: Helpers.getFallbackIcon(restaurant.type),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isAvailable
                                ? AppColors.textPrimary
                                : AppColors.textHint,
                            decoration: isAvailable
                                ? null
                                : TextDecoration.lineThrough,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ExpandableDescription(
                          text: item.description,
                          maxChars: 40,
                          style: TextStyle(
                            fontSize: 13,
                            color: isAvailable
                                ? AppColors.textSecondary
                                : AppColors.textHint,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          Helpers.formatPrice(item.price),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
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
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (isRestaurantOpen && isAvailable)
                      ? () => _addItemToCart(context)
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isAvailable
                        ? AppColors.primary
                        : AppColors.textHint,
                    disabledBackgroundColor: AppColors.textHint,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Add to Basket',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
