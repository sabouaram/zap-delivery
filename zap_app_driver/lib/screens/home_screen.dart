import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/driver_provider.dart';
import '../providers/auth_provider.dart';
import '../services/fcm_service.dart';
import '../utils/app_colors.dart';
import '../widgets/order_card.dart';
import 'order_detail_screen.dart';
import 'connectivity_banner.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with ConnectivityMixin<HomeScreen> {
  bool _isToggling = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final driver = context.read<DriverProvider>();
      final fcm = FCMService();
      fcm.onMessageReceived = (_) {
        driver.onPushNotification();
      };
      startHealthCheck();
    });
  }

  @override
  void dispose() {
    stopHealthCheck();
    super.dispose();
  }

  Future<void> _handleToggleActive(BuildContext context) async {
    if (_isToggling) return;
    setState(() => _isToggling = true);
    try {
      await context.read<DriverProvider>().toggleActive();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isToggling = false);
    }
  }

  Future<void> _handleRefresh(BuildContext context) async {
    try {
      await context.read<DriverProvider>().fetchAvailableOrders();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _handleAccept(BuildContext context, int orderId) async {
    final driver = context.read<DriverProvider>();
    try {
      final result = await driver.acceptOrder(orderId);

      if (!mounted) return;

      switch (result) {
        case AcceptResult.success:
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Order accepted! Check Active Orders.'),
              backgroundColor: AppColors.success,
              duration: Duration(seconds: 2),
            ),
          );
          break;
        case AcceptResult.alreadyTaken:
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('This order is no longer available.'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
          break;
        case AcceptResult.failed:
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(friendlyError(driver.error)),
              backgroundColor: AppColors.error,
              duration: const Duration(seconds: 3),
            ),
          );
          break;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _handleReject(BuildContext context, int orderId) async {
    try {
      await context.read<DriverProvider>().rejectOrder(orderId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final driver = context.watch<DriverProvider>();
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Hello, ${auth.userName ?? "Driver"}'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: driver.isActive ? () => _handleRefresh(context) : null,
          ),
        ],
      ),
      body: wrapWithConnectivityBanner(
        Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: driver.isActive
                    ? AppColors.primary
                    : Colors.grey.shade700,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    driver.isActive ? 'You are Online' : 'You are Offline',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    driver.isActive
                        ? 'Receiving orders nearby'
                        : 'Go online to receive orders',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: 200,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isToggling
                          ? null
                          : () => _handleToggleActive(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: driver.isActive
                            ? Colors.red.shade400
                            : AppColors.success,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: _isToggling
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              driver.isActive ? 'Go Offline' : 'Go Online',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),

            if (driver.error != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  friendlyError(driver.error),
                  style: const TextStyle(color: AppColors.error),
                ),
              ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Row(
                children: [
                  const Text(
                    'Available Orders',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  if (driver.isActive)
                    Text(
                      '${driver.availableOrders.length}',
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ),

            Expanded(
              child: !driver.isActive
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.wifi_off,
                            size: 64,
                            color: AppColors.offline,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Go online to see available orders',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    )
                  : driver.availableOrders.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 64,
                            color: AppColors.offline,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No orders available nearby',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => _handleRefresh(context),
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: driver.availableOrders.length,
                        itemBuilder: (ctx, i) {
                          final order = driver.availableOrders[i];
                          return OrderCard(
                            order: order,
                            showActions: true,
                            onAccept: () => _handleAccept(context, order.id),
                            onReject: () => _handleReject(context, order.id),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => OrderDetailScreen(order: order),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
