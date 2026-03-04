import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:zap_app/models/restaurant.dart';
import 'package:zap_app/utils/helpers.dart';
import 'package:zap_app/widgets/expandable_description.dart';
import '../models/menu_item.dart';
import '../providers/restaurant_provider.dart';
import '../providers/cart_provider.dart';
import '../utils/colors.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({Key? key}) : super(key: key);

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  Timer? _restaurantRefreshTimer;
  String _query = '';

  void _startRestaurantRefresh() {
    if (_restaurantRefreshTimer != null && _restaurantRefreshTimer!.isActive)
      return;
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startRestaurantRefresh();
  }

  @override
  void dispose() {
    _restaurantRefreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<RestaurantProvider, CartProvider>(
      builder: (context, restaurantProvider, cartProvider, _) {
        final List<MenuItem> allItems = [];
        for (final restaurant in restaurantProvider.restaurants) {
          for (final category in restaurant.categories) {
            allItems.addAll(category.items);
          }
        }
        final results = _query.isNotEmpty
            ? allItems
                  .where(
                    (item) =>
                        item.name.toLowerCase().contains(
                          _query.toLowerCase(),
                        ) ||
                        item.description.toLowerCase().contains(
                          _query.toLowerCase(),
                        ),
                  )
                  .toList()
            : <MenuItem>[];
        return Scaffold(
          appBar: AppBar(
            title: Text('Search'),
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.textPrimary,
            elevation: 1,
          ),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search for items...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    filled: true,
                    fillColor: AppColors.surface,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _query = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                if (_query.isNotEmpty)
                  Expanded(
                    child: results.isEmpty
                        ? Center(child: Text('No items found.'))
                        : ListView.builder(
                            itemCount: results.length,
                            itemBuilder: (context, index) {
                              final item = results[index];
                              Restaurant? foundRestaurant;
                              for (final restaurant
                                  in restaurantProvider.restaurants) {
                                for (final category in restaurant.categories) {
                                  if (category.items.any(
                                    (i) => i.id == item.id,
                                  )) {
                                    foundRestaurant = restaurant;
                                    break;
                                  }
                                }
                                if (foundRestaurant != null) break;
                              }
                              final isAvailable = item.isAvailable;
                              return Card(
                                margin: const EdgeInsets.symmetric(vertical: 6),
                                child: ListTile(
                                  leading:
                                      item.imageUrl != null &&
                                          item.imageUrl!.isNotEmpty
                                      ? Image.network(
                                          item.imageUrl!,
                                          width: 48,
                                          height: 48,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  Helpers.getFallbackIcon(
                                                    foundRestaurant?.type,
                                                  ),
                                        )
                                      : Helpers.getFallbackIcon(
                                          foundRestaurant?.type,
                                        ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.name,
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
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        Helpers.formatPrice(item.price),
                                        style: TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (foundRestaurant != null)
                                        Text(
                                          foundRestaurant.name,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ExpandableDescription(
                                        text: item.description,
                                        maxChars: 25,
                                        style: TextStyle(
                                          color: isAvailable
                                              ? AppColors.textSecondary
                                              : AppColors.textHint,
                                        ),
                                      ),

                                      if (!isAvailable)
                                        Padding(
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
                                  trailing: ElevatedButton(
                                    onPressed:
                                        (foundRestaurant == null ||
                                            !isAvailable)
                                        ? null
                                        : () {
                                            cartProvider.addItem(
                                              item: item,
                                              restaurantId:
                                                  foundRestaurant?.id ?? 0,
                                              restaurantName:
                                                  foundRestaurant?.name ?? '',
                                            );
                                            Helpers.showSnackBar(
                                              context,
                                              '${item.name} added to basket',
                                            );
                                          },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: isAvailable
                                          ? AppColors.primary
                                          : AppColors.textHint,
                                      foregroundColor: Colors.white,
                                    ),
                                    child: Text('Add'),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
