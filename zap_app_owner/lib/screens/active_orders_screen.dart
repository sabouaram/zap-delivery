import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/order_provider.dart';
import '../utils/app_colors.dart';
import '../widgets/order_card.dart';
import 'connectivity_banner.dart';
import 'order_details_screen.dart';

class ActiveOrdersScreen extends StatefulWidget {
  const ActiveOrdersScreen({super.key});

  @override
  State<ActiveOrdersScreen> createState() => _ActiveOrdersScreenState();
}

class _ActiveOrdersScreenState extends State<ActiveOrdersScreen>
    with WidgetsBindingObserver, ConnectivityMixin<ActiveOrdersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadOrders();
      startHealthCheck();
    });
  }

  @override
  void dispose() {
    stopHealthCheck();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _loadOrders();
    }
  }

  Future<void> _loadOrders() async {
    try {
      if (mounted) {
        await Provider.of<OrderProvider>(context, listen: false)
            .loadActiveOrders();
      }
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

  @override
  Widget build(BuildContext context) {
    return wrapWithConnectivityBanner(
      Consumer<OrderProvider>(
        builder: (context, provider, _) {
          if (provider.isLoadingActive) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.activeOrders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.shopping_bag_outlined,
                      size: 80, color: AppColors.textHint),
                  const SizedBox(height: 16),
                  Text('No Active Orders',
                      style: GoogleFonts.inter(
                          fontSize: 20, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text('Active orders will appear here',
                      style: GoogleFonts.inter(
                          fontSize: 14, color: AppColors.textSecondary)),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _loadOrders,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.activeOrders.length,
              itemBuilder: (context, index) {
                final order = provider.activeOrders[index];
                return OrderCard(
                  order: order,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => OrderDetailsScreen(order: order)),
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
