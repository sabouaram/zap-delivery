import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/restaurant.dart';
import '../providers/restaurant_provider.dart';
import '../utils/app_colors.dart';
import '../widgets/menu_item_card.dart';
import 'add_category_screen.dart';
import 'add_menu_item_screen.dart';
import 'connectivity_banner.dart';
import 'edit_menu_item_screen.dart';

class MenuManagementScreen extends StatefulWidget {
  final Restaurant restaurant;

  const MenuManagementScreen({super.key, required this.restaurant});

  @override
  State<MenuManagementScreen> createState() => _MenuManagementScreenState();
}

class _MenuManagementScreenState extends State<MenuManagementScreen>
    with ConnectivityMixin<MenuManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCategories();
      startHealthCheck();
    });
  }

  @override
  void dispose() {
    stopHealthCheck();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      await Provider.of<RestaurantProvider>(context, listen: false)
          .loadCategories(widget.restaurant.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e), style: GoogleFonts.inter()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _deleteCategory(
      BuildContext context, category, RestaurantProvider provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Category', style: GoogleFonts.inter()),
        content: Text(
          'Delete ${category.name}? All items in this category will also be deleted.',
          style: GoogleFonts.inter(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.inter()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete',
                style: GoogleFonts.inter(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      try {
        await provider.deleteCategory(category.id);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(friendlyError(e), style: GoogleFonts.inter()),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  Future<void> _deleteMenuItem(
      BuildContext context, item, RestaurantProvider provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Item', style: GoogleFonts.inter()),
        content: Text('Delete ${item.name}?', style: GoogleFonts.inter()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.inter()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete',
                style: GoogleFonts.inter(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      try {
        await provider.deleteMenuItem(widget.restaurant.id, item.id);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(friendlyError(e), style: GoogleFonts.inter()),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: Text(
          widget.restaurant.name,
          style: GoogleFonts.inter(
              fontWeight: FontWeight.w600, color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: wrapWithConnectivityBanner(
        Consumer<RestaurantProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (provider.categories.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.menu_book_outlined,
                        size: 80, color: AppColors.textHint),
                    const SizedBox(height: 16),
                    Text('No Categories Yet',
                        style: GoogleFonts.inter(
                            fontSize: 20, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text('Add categories to organize your menu',
                        style: GoogleFonts.inter(
                            fontSize: 14, color: AppColors.textSecondary)),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.categories.length,
              itemBuilder: (context, index) {
                final category = provider.categories[index];
                final items = provider.menuItemsByCategory[category.id] ?? [];

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: AppColors.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                category.name,
                                style: GoogleFonts.inter(
                                    fontSize: 18, fontWeight: FontWeight.w600),
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.add_circle,
                                      color: AppColors.primary),
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => AddMenuItemScreen(
                                        restaurantId: widget.restaurant.id,
                                        categoryId: category.id,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(Icons.delete_outline,
                                      color: AppColors.error),
                                  onPressed: () => _deleteCategory(
                                      context, category, provider),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (items.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Center(
                              child: Text(
                                'No items in this category',
                                style: GoogleFonts.inter(
                                    fontSize: 14, color: AppColors.textHint),
                              ),
                            ),
                          )
                        else
                          ...items.map((item) => MenuItemCard(
                                item: item,
                                onEdit: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => EditMenuItemScreen(
                                      item: item,
                                      restaurantId: widget.restaurant.id,
                                    ),
                                  ),
                                ),
                                onDelete: () =>
                                    _deleteMenuItem(context, item, provider),
                              )),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                AddCategoryScreen(restaurantId: widget.restaurant.id),
          ),
        ),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label:
            Text('Add Category', style: GoogleFonts.inter(color: Colors.white)),
      ),
    );
  }
}
