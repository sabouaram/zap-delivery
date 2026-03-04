import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:owner_app/screens/login_screen.dart';
import 'package:owner_app/services/fcm_service.dart';
import 'package:owner_app/utils/constants.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/auth_provider.dart';
import '../providers/order_provider.dart';
import '../providers/restaurant_provider.dart';
import '../utils/app_colors.dart';
import 'active_orders_screen.dart';
import 'connectivity_banner.dart';
import 'history_screen.dart';
import 'restaurants_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with WidgetsBindingObserver, ConnectivityMixin<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    RestaurantsScreen(),
    ActiveOrdersScreen(),
    HistoryScreen(),
  ];

  Future<void> _refreshDataOnResume() async {
    try {
      if (mounted) {
        await Future.wait([
          Provider.of<RestaurantProvider>(context, listen: false)
              .loadRestaurants(),
          Provider.of<OrderProvider>(context, listen: false).loadActiveOrders(),
        ]);
      }
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      startHealthCheck();
      Provider.of<RestaurantProvider>(context, listen: false)
          .startAutoRefresh();
      Provider.of<OrderProvider>(context, listen: false).startAutoRefresh();
      _initializeFCM();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      startHealthCheck();
      _refreshDataOnResume();
      Provider.of<RestaurantProvider>(context, listen: false)
          .startAutoRefresh();
      Provider.of<OrderProvider>(context, listen: false).startAutoRefresh();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      stopHealthCheck();
      Provider.of<RestaurantProvider>(context, listen: false).stopAutoRefresh();
      Provider.of<OrderProvider>(context, listen: false).stopAutoRefresh();
    }
  }

  Future<void> _initializeFCM() async {
    try {
      await FCMService().initialize();
    } catch (_) {}
  }

  @override
  void dispose() {
    stopHealthCheck();
    WidgetsBinding.instance.removeObserver(this);
    Provider.of<RestaurantProvider>(context, listen: false).stopAutoRefresh();
    Provider.of<OrderProvider>(context, listen: false).stopAutoRefresh();
    super.dispose();
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Logout', style: GoogleFonts.inter()),
        content: Text('Are you sure you want to logout?',
            style: GoogleFonts.inter()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.inter()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Logout',
                style: GoogleFonts.inter(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      Provider.of<RestaurantProvider>(context, listen: false).stopAutoRefresh();
      Provider.of<OrderProvider>(context, listen: false).stopAutoRefresh();

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.jwtTokenKey);
      await prefs.remove(AppConstants.selectedRestaurantKey);
      await Provider.of<AuthProvider>(context, listen: false).logout();

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                friendlyError(e, fallback: 'Logout failed. Please try again.'),
                style: GoogleFonts.inter()),
            backgroundColor: AppColors.error,
          ),
        );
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
          'Zap Delivery Owner',
          style: GoogleFonts.inter(
              fontWeight: FontWeight.w600, color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: wrapWithConnectivityBanner(
        _screens[_currentIndex],
      ),
      bottomNavigationBar: Consumer<OrderProvider>(
        builder: (context, orderProvider, _) {
          final activeOrdersCount = orderProvider.activeOrders.length;
          return BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) {
              setState(() => _currentIndex = index);
              if (index == 2) {
                Provider.of<OrderProvider>(context, listen: false)
                    .loadCompletedOrders();
              }
            },
            selectedItemColor: AppColors.primary,
            unselectedItemColor: AppColors.textSecondary,
            selectedLabelStyle:
                GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
            unselectedLabelStyle: GoogleFonts.inter(fontSize: 12),
            items: [
              const BottomNavigationBarItem(
                icon: Icon(Icons.restaurant_menu),
                label: 'Menu',
              ),
              BottomNavigationBarItem(
                icon: activeOrdersCount > 0
                    ? Badge(
                        label: Text('$activeOrdersCount'),
                        backgroundColor: AppColors.error,
                        child: const Icon(Icons.shopping_bag),
                      )
                    : const Icon(Icons.shopping_bag),
                label: 'Active Orders',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.history),
                label: 'History',
              ),
            ],
          );
        },
      ),
    );
  }
}
