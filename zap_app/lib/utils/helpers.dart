import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:zap_app/utils/colors.dart';
import 'package:zap_app/utils/constants.dart';

class Helpers {
  static void showSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    final messenger = ScaffoldMessenger.of(context);

    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  static void showLoadingDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );
  }

  static void hideLoadingDialog(BuildContext context) {
    Navigator.of(context).pop();
  }

  static Future<bool> checkBackendHealth() async {
    try {
      final response = await http
          .get(Uri.parse('${AppConstants.baseUrl}/health'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } on TimeoutException {
      return false;
    } on SocketException {
      return false;
    } on http.ClientException {
      return false;
    } catch (_) {
      return false;
    }
  }

  static Color parseStatusColor(String colorHex) {
    colorHex = colorHex.replaceAll('#', '');
    return Color(int.parse('FF$colorHex', radix: 16));
  }

  static String formatPhoneNumber(String phone) {
    if (phone.length == 8) {
      return '+961 ${phone.substring(0, 2)} ${phone.substring(2, 5)} ${phone.substring(5)}';
    } else if (phone.length == 7) {
      return '+961 ${phone.substring(0, 1)} ${phone.substring(1, 4)} ${phone.substring(4)}';
    }
    return phone;
  }

  static String formatPrice(double price) {
    return '\$${price.toStringAsFixed(2)}';
  }

  static String formatDistance(double km) {
    if (km < 1) {
      return '${(km * 1000).toStringAsFixed(0)}m';
    }
    return '${km.toStringAsFixed(1)}km';
  }

  static double distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371;
    final dLat = _deg2rad(lat2 - lat1);
    final dLon = _deg2rad(lon2 - lon1);
    final a =
        (sin(dLat / 2) * sin(dLat / 2)) +
        cos(_deg2rad(lat1)) *
            cos(_deg2rad(lat2)) *
            (sin(dLon / 2) * sin(dLon / 2));
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  static double _deg2rad(double deg) => deg * (pi / 180);

  static String estimateTravelTime(
    double lat1,
    double lon1,
    double lat2,
    double lon2, {
    double speedKmh = 40,
  }) {
    try {
      final dist = distanceKm(lat1, lon1, lat2, lon2);
      if (dist <= 0) return 'ETA: now';
      final hours = dist / speedKmh;
      final minutes = (hours * 60).round();
      if (minutes < 60) return 'ETA: ${minutes}m';
      final h = minutes ~/ 60;
      final m = minutes % 60;
      return 'ETA: ${h}h ${m}m';
    } catch (_) {
      return 'ETA: --';
    }
  }

  static String formatTimeDisplay(String createdAt) {
    try {
      final dateTime = DateTime.parse(createdAt);
      final now = DateTime.now();
      final difference = now.difference(dateTime);

      if (difference.inMinutes < 1) {
        return 'Just now';
      } else if (difference.inMinutes < 60) {
        return '${difference.inMinutes}m ago';
      } else if (difference.inHours < 24) {
        return '${difference.inHours}h ago';
      } else if (difference.inDays < 7) {
        return '${difference.inDays}d ago';
      } else {
        return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
      }
    } catch (_) {
      if (createdAt.isEmpty) return 'Unknown time';
      try {
        return createdAt.split('T').first;
      } catch (_) {
        return createdAt;
      }
    }
  }

  static IconData getShopTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'restaurant':
        return Icons.restaurant;
      case 'grocery':
        return Icons.shopping_basket;
      case 'pharmacy':
        return Icons.local_pharmacy;
      case 'tobacco':
        return Icons.smoking_rooms;
      case 'drinks':
        return Icons.local_drink;
      case 'bakery':
        return Icons.bakery_dining;
      case 'butchery':
        return Icons.store;
      default:
        return Icons.store;
    }
  }

  static Widget getFallbackIcon(String? type, {double size = 32}) {
    switch (type?.toLowerCase()) {
      case 'bakery':
        return Icon(Icons.bakery_dining, size: size, color: AppColors.textHint);
      case 'butchery':
        return Icon(Icons.set_meal, size: size, color: AppColors.textHint);
      case 'cafe':
        return Icon(Icons.local_cafe, size: size, color: AppColors.textHint);
      case 'drinks':
        return Icon(Icons.local_bar, size: size, color: AppColors.textHint);
      case 'grocery':
        return Icon(
          Icons.local_grocery_store,
          size: size,
          color: AppColors.textHint,
        );
      case 'pharmacy':
        return Icon(
          Icons.medical_services,
          size: size,
          color: AppColors.textHint,
        );
      case 'restaurant':
        return Icon(Icons.restaurant, size: size, color: AppColors.textHint);
      case 'tobacco':
        return Icon(
          Icons.smoking_rooms,
          size: size,
          color: AppColors.textHint,
        );
      default:
        return Icon(Icons.fastfood, size: size, color: AppColors.textHint);
    }
  }
}
