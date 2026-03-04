import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:zap_app/providers/banner_provider.dart';
import 'package:zap_app/screens/basket_screen.dart';
import 'package:zap_app/screens/orders_screen.dart';
import 'package:zap_app/screens/profile_screen.dart';
import 'package:zap_app/widgets/banner_widget.dart';
import '../../providers/location_provider.dart';
import '../../providers/restaurant_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/order_provider.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/shop_type_icon.dart';
import '../../widgets/restaurant_card.dart';
import '../../widgets/location_selection_dialog.dart';
import 'restaurant_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final int? initialTabIndex;

  const HomeScreen({Key? key, this.initialTabIndex}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  bool _isInitialized = false;
  bool _isInitializingLocation = false;
  bool _hasNetworkError = false;
  String _networkErrorMessage = '';
  Timer? _autoRefreshTimer;
  Timer? _healthCheckTimer;
  AppLifecycleState? _appLifecycleState;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _appLifecycleState = AppLifecycleState.resumed;
    if (widget.initialTabIndex != null) {
      _selectedIndex = widget.initialTabIndex!;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _initializeLocation();
      _startSilentAutoRefresh();
      _startHealthCheck();
      final bannerProvider = Provider.of<BannerProvider>(
        context,
        listen: false,
      );
      bannerProvider.fetchBanners();
      bannerProvider.startAutoRefresh();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appLifecycleState = state;

    switch (state) {
      case AppLifecycleState.resumed:
        _startSilentAutoRefresh();
        _startHealthCheck();
        Provider.of<BannerProvider>(context, listen: false).startAutoRefresh();
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _stopSilentAutoRefresh();
        _stopHealthCheck();
        Provider.of<BannerProvider>(context, listen: false).stopAutoRefresh();
        break;
    }
  }

  void _startSilentAutoRefresh() {
    if (_autoRefreshTimer != null && _autoRefreshTimer!.isActive) return;

    final restaurantProvider = Provider.of<RestaurantProvider>(
      context,
      listen: false,
    );

    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 8), (_) async {
      if (_appLifecycleState == AppLifecycleState.resumed && mounted) {
        await restaurantProvider.silentUpdateRestaurants();
      }
    });
  }

  void _stopSilentAutoRefresh() {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = null;
  }

  void _startHealthCheck() {
    if (_healthCheckTimer != null && _healthCheckTimer!.isActive) return;

    _healthCheckTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
      if (_appLifecycleState == AppLifecycleState.resumed && mounted) {
        final isHealthy = await Helpers.checkBackendHealth();
        if (!isHealthy && mounted) {
          setState(() {
            _hasNetworkError = true;
            _networkErrorMessage =
                'Cannot connect to the server. Please check your internet or try again later.';
          });
        } else if (isHealthy && _hasNetworkError && mounted) {
          setState(() {
            _hasNetworkError = false;
            _networkErrorMessage = '';
          });
        }
      }
    });
  }

  void _stopHealthCheck() {
    _healthCheckTimer?.cancel();
    _healthCheckTimer = null;
  }

  Future<void> _initializeLocation() async {
    if (_isInitialized) return;
    _isInitialized = true;

    setState(() {
      _isInitializingLocation = true;
      _hasNetworkError = false;
      _networkErrorMessage = '';
    });

    final locationProvider = Provider.of<LocationProvider>(
      context,
      listen: false,
    );
    final restaurantProvider = Provider.of<RestaurantProvider>(
      context,
      listen: false,
    );

    try {
      final success = await locationProvider.getCurrentLocation();

      if (success) {
        try {
          await locationProvider.updateLocationOnBackend();
        } catch (_) {
          setState(() {
            _hasNetworkError = true;
            _networkErrorMessage =
                'Unable to update your location. Please check your internet connection.';
          });
        }

        try {
          await restaurantProvider.fetchNearbyRestaurants();
        } catch (_) {
          setState(() {
            _hasNetworkError = true;
            _networkErrorMessage =
                'Unable to fetch nearby restaurants. Please check your internet connection.';
          });
        }

        if (mounted) {
          setState(() {
            _isInitializingLocation = false;
          });
        }
      } else {
        if (locationProvider.latitude != null &&
            locationProvider.longitude != null &&
            locationProvider.currentAddress.isNotEmpty) {
          try {
            await locationProvider.updateLocationOnBackend();
          } catch (_) {
          }

          try {
            await restaurantProvider.fetchNearbyRestaurants();
          } catch (_) {
            setState(() {
              _hasNetworkError = true;
              _networkErrorMessage =
                  'Unable to fetch nearby restaurants. Please check your internet connection.';
            });
          }

          if (mounted) {
            setState(() {
              _isInitializingLocation = false;
            });
          }
        } else {
          if (mounted) {
            Helpers.showSnackBar(
              context,
              'Unable to get location. Please enable location services.',
              isError: true,
            );
            setState(() {
              _isInitializingLocation = false;
            });
          }
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isInitializingLocation = false;
          _hasNetworkError = true;
          _networkErrorMessage =
              'Network error occurred. Please check your connection.';
        });
      }
    }
  }

  Widget _buildNetworkErrorBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off, color: AppColors.error, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _networkErrorMessage,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.error,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            color: AppColors.error,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: () {
              _isInitialized = false;
              _initializeLocation();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildIconWithBadge(IconData icon, int count) {
    return Stack(
      children: [
        Icon(icon),
        if (count > 0)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(8),
              ),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Text(
                count > 99 ? '99+' : count.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHomeContent() {
    final restaurantProvider = Provider.of<RestaurantProvider>(context);
    final locationProvider = Provider.of<LocationProvider>(context);

    if (_isInitializingLocation) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              'Loading ...',
              style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        try {
          await restaurantProvider.fetchNearbyRestaurants();
          setState(() {
            _hasNetworkError = false;
            _networkErrorMessage = '';
          });
        } catch (e) {
          setState(() {
            _hasNetworkError = true;
            _networkErrorMessage =
                'Unable to load restaurants. Please check your internet or try again later.';
          });
        }
      },
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_hasNetworkError) _buildNetworkErrorBanner(),

                  GestureDetector(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (_) => const LocationSelectionDialog(),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Delivering to',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  locationProvider.currentAddress.isEmpty
                                      ? 'Select your location'
                                      : locationProvider.currentAddress,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.edit,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const BannerCarousel(),
                  const SizedBox(height: 24),
                  const Text(
                    'What are you looking for?',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 90,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: AppConstants.shopTypes.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 16),
                            child: ShopTypeIcon(shopType: 'all'),
                          );
                        }

                        final shopType = AppConstants.shopTypes[index - 1];
                        return Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: ShopTypeIcon(shopType: shopType),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    restaurantProvider.selectedShopType == 'all'
                        ? 'Nearby Places'
                        : '${restaurantProvider.selectedShopType[0].toUpperCase()}${restaurantProvider.selectedShopType.substring(1)} Nearby',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_hasNetworkError && restaurantProvider.restaurants.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 40,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.wifi_off,
                      size: 60,
                      color: AppColors.error.withOpacity(0.7),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _networkErrorMessage.isNotEmpty
                          ? _networkErrorMessage
                          : 'Unable to load restaurants. Please check your connection.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.error),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        _isInitialized = false;
                        _initializeLocation();
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else if (restaurantProvider.isLoading)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (restaurantProvider.error != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 40,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 60,
                      color: AppColors.error.withOpacity(0.5),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      restaurantProvider.error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.error),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        _isInitialized = false;
                        _initializeLocation();
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (restaurantProvider.restaurants.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 60),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.store_outlined,
                      size: 80,
                      color: AppColors.textHint,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No ${restaurantProvider.selectedShopType == 'all' ? 'places' : restaurantProvider.selectedShopType} nearby',
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final restaurant = restaurantProvider.restaurants[index];
                  return RestaurantCard(
                    restaurant: restaurant,
                    onTap: () {
                      if (restaurant.isOpen) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                RestaurantDetailScreen(restaurant: restaurant),
                          ),
                        );
                      } else {
                        Helpers.showSnackBar(
                          context,
                          'This restaurant is currently closed',
                          isError: true,
                        );
                      }
                    },
                  );
                }, childCount: restaurantProvider.restaurants.length),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeContent(),
      const BasketScreen(),
      const OrdersScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _selectedIndex == 0
          ? AppBar(
              title: const Text('Home'),
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.textPrimary,
              elevation: 1,
              actions: [
                IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () {
                    Navigator.of(context).pushNamed('/search');
                  },
                ),
              ],
            )
          : null,
      body: SafeArea(child: pages[_selectedIndex]),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Consumer2<CartProvider, OrderProvider>(
          builder: (context, cartProvider, orderProvider, _) {
            return BottomNavigationBar(
              currentIndex: _selectedIndex,
              onTap: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              backgroundColor: Colors.transparent,
              elevation: 0,
              selectedItemColor: AppColors.primary,
              unselectedItemColor: AppColors.textSecondary,
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
              type: BottomNavigationBarType.fixed,
              items: [
                const BottomNavigationBarItem(
                  icon: Icon(Icons.home_outlined),
                  activeIcon: Icon(Icons.home),
                  label: 'Home',
                ),
                BottomNavigationBarItem(
                  icon: _buildIconWithBadge(
                    Icons.shopping_cart_outlined,
                    cartProvider.itemCount,
                  ),
                  activeIcon: _buildIconWithBadge(
                    Icons.shopping_cart,
                    cartProvider.itemCount,
                  ),
                  label: 'Basket',
                ),
                BottomNavigationBarItem(
                  icon: _buildIconWithBadge(
                    Icons.list_alt_outlined,
                    orderProvider.activeOrderCount,
                  ),
                  activeIcon: _buildIconWithBadge(
                    Icons.list_alt,
                    orderProvider.activeOrderCount,
                  ),
                  label: 'Orders',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline),
                  activeIcon: Icon(Icons.person),
                  label: 'Profile',
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoRefreshTimer?.cancel();
    _healthCheckTimer?.cancel();
    super.dispose();
  }
}
