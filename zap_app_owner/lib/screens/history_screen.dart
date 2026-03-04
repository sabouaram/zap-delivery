import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/order_provider.dart';
import '../utils/app_colors.dart';
import '../widgets/order_card.dart';
import 'connectivity_banner.dart';
import 'order_details_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with ConnectivityMixin<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => startHealthCheck());
  }

  @override
  void dispose() {
    stopHealthCheck();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    try {
      if (mounted) {
        await Provider.of<OrderProvider>(context, listen: false)
            .loadCompletedOrders();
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
          if (provider.isLoadingCompleted) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.completedOrders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.history,
                      size: 80, color: AppColors.textHint),
                  const SizedBox(height: 16),
                  Text('No Order History',
                      style: GoogleFonts.inter(
                          fontSize: 20, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text('Completed orders will appear here',
                      style: GoogleFonts.inter(
                          fontSize: 14, color: AppColors.textSecondary)),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _loadHistory,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.completedOrders.length,
              itemBuilder: (context, index) {
                final order = provider.completedOrders[index];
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
