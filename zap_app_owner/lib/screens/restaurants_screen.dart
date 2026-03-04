import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../providers/restaurant_provider.dart';
import '../utils/app_colors.dart';
import 'connectivity_banner.dart';
import 'menu_management_screen.dart';

class RestaurantsScreen extends StatefulWidget {
  const RestaurantsScreen({super.key});

  @override
  State<RestaurantsScreen> createState() => _RestaurantsScreenState();
}

class _RestaurantsScreenState extends State<RestaurantsScreen>
    with ConnectivityMixin<RestaurantsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<RestaurantProvider>(context, listen: false);
      if (provider.restaurants.isEmpty && !provider.isLoading) {
        provider.loadRestaurants();
      }
      startHealthCheck();
    });
  }

  @override
  void dispose() {
    stopHealthCheck();
    super.dispose();
  }

  Future<void> _refreshRestaurants() async {
    try {
      await Provider.of<RestaurantProvider>(context, listen: false)
          .loadRestaurants();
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

  Future<void> _updateRestaurantImage(
      BuildContext context, restaurant, RestaurantProvider provider) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (image != null) {
      try {
        final success = await provider.updateRestaurant(
          restaurantId: restaurant.id,
          imageFile: File(image.path),
        );
        if (success && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Restaurant logo updated successfully',
                  style: GoogleFonts.inter()),
              backgroundColor: AppColors.success,
            ),
          );
        } else if (!success && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(friendlyError(provider.errorMessage),
                  style: GoogleFonts.inter()),
              backgroundColor: AppColors.error,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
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

  Future<void> _updatePhoneNumber(
      BuildContext context, restaurant, RestaurantProvider provider) async {
    final controller = TextEditingController(text: restaurant.phoneNumber);
    final newPhone = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Update Phone Number',
            style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: 'Phone Number',
            labelStyle: GoogleFonts.inter(),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
          keyboardType: TextInputType.phone,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.inter()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text('Update',
                style: GoogleFonts.inter(color: AppColors.primary)),
          ),
        ],
      ),
    );

    if (newPhone != null &&
        newPhone.isNotEmpty &&
        newPhone != restaurant.phoneNumber) {
      try {
        final success = await provider.updateRestaurant(
          restaurantId: restaurant.id,
          phoneNumber: newPhone,
        );
        if (success && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Phone number updated successfully',
                  style: GoogleFonts.inter()),
              backgroundColor: AppColors.success,
            ),
          );
        } else if (!success && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(friendlyError(provider.errorMessage),
                  style: GoogleFonts.inter()),
              backgroundColor: AppColors.error,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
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
    return wrapWithConnectivityBanner(
      Consumer<RestaurantProvider>(
        builder: (context, provider, _) {
          if (provider.errorMessage != null && !provider.isLoading) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 80, color: AppColors.error),
                  const SizedBox(height: 16),
                  Text('Unable to Load Restaurants',
                      style: GoogleFonts.inter(
                          fontSize: 20, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      friendlyError(provider.errorMessage),
                      style: GoogleFonts.inter(
                          fontSize: 14, color: AppColors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      provider.clearError();
                      _refreshRestaurants();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 16),
                    ),
                    child: Text('Retry',
                        style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
                  ),
                ],
              ),
            );
          }

          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.restaurants.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.store_outlined,
                      size: 80, color: AppColors.textHint),
                  const SizedBox(height: 16),
                  Text('No Restaurants Yet',
                      style: GoogleFonts.inter(
                          fontSize: 20, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text('Create your first restaurant',
                      style: GoogleFonts.inter(
                          fontSize: 14, color: AppColors.textSecondary)),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refreshRestaurants,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.restaurants.length,
              itemBuilder: (context, index) {
                final restaurant = provider.restaurants[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: provider.selectedRestaurant?.id == restaurant.id
                          ? AppColors.primary
                          : AppColors.border,
                      width: provider.selectedRestaurant?.id == restaurant.id
                          ? 2
                          : 1,
                    ),
                  ),
                  child: InkWell(
                    onTap: () async {
                      try {
                        provider.selectRestaurant(restaurant);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                MenuManagementScreen(restaurant: restaurant),
                          ),
                        );
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(friendlyError(e),
                                  style: GoogleFonts.inter()),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                onTap: () => _updateRestaurantImage(
                                    context, restaurant, provider),
                                child: Container(
                                  width: 70,
                                  height: 70,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    color: AppColors.surfaceLight,
                                    border: Border.all(
                                        color: AppColors.border, width: 1),
                                  ),
                                  child: restaurant.logoUrl != null
                                      ? ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          child: CachedNetworkImage(
                                            imageUrl: restaurant.logoUrl!,
                                            fit: BoxFit.cover,
                                            key: ValueKey(restaurant.logoUrl),
                                            placeholder: (context, url) =>
                                                const Center(
                                                    child:
                                                        CircularProgressIndicator(
                                                            strokeWidth: 2)),
                                            errorWidget:
                                                (context, url, error) => Icon(
                                              Icons.store,
                                              size: 32,
                                              color: AppColors.textHint,
                                            ),
                                          ),
                                        )
                                      : Icon(Icons.store,
                                          size: 32, color: AppColors.textHint),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            restaurant.name,
                                            style: GoogleFonts.inter(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                        Switch(
                                          value: restaurant.isOpen,
                                          onChanged: (value) async {
                                            try {
                                              await provider.updateRestaurant(
                                                restaurantId: restaurant.id,
                                                isOpen: value,
                                              );
                                            } catch (e) {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(SnackBar(
                                                  content: Text(
                                                      friendlyError(e),
                                                      style:
                                                          GoogleFonts.inter()),
                                                  backgroundColor:
                                                      AppColors.error,
                                                ));
                                              }
                                            }
                                          },
                                          activeColor: AppColors.success,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: restaurant.isOpen
                                            ? AppColors.success.withOpacity(0.1)
                                            : AppColors.error.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        restaurant.isOpen ? 'OPEN' : 'CLOSED',
                                        style: GoogleFonts.inter(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: restaurant.isOpen
                                              ? AppColors.success
                                              : AppColors.error,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            restaurant.address,
                            style: GoogleFonts.inter(
                                fontSize: 14, color: AppColors.textSecondary),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(Icons.phone,
                                  size: 16, color: AppColors.textHint),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  restaurant.phoneNumber,
                                  style: GoogleFonts.inter(
                                      fontSize: 14,
                                      color: AppColors.textSecondary),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => _updatePhoneNumber(
                                    context, restaurant, provider),
                                icon: const Icon(Icons.edit, size: 16),
                                label: Text('Update',
                                    style: GoogleFonts.inter(fontSize: 12)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
