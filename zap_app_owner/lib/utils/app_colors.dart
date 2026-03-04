import 'package:flutter/material.dart';

class AppColors {
  static const Color cardBackground = Color(0xFFF8F9FA);
  // Primary Colors
  static const Color primary = Color(0xFFFF6B35); // Vibrant orange
  static const Color primaryDark = Color(0xFFE85A2A);
  static const Color primaryLight = Color(0xFFFF8C5A);

  // Secondary Colors
  static const Color secondary = Color(0xFF2D3142); // Dark blue-gray
  static const Color secondaryLight = Color(0xFF4F5D75);

  // Background Colors
  static const Color background = Color(0xFFF8F9FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceLight = Color(0xFFF5F5F5);

  // Text Colors
  static const Color textPrimary = Color(0xFF2D3142);
  static const Color textSecondary = Color(0xFF6C757D);
  static const Color textHint = Color(0xFFADB5BD);
  static const Color textWhite = Color(0xFFFFFFFF);

  // Status Colors
  static const Color success = Color(0xFF28A745);
  static const Color error = Color(0xFFDC3545);
  static const Color warning = Color(0xFFFFC107);
  static const Color info = Color(0xFF17A2B8);

  // Border Colors
  static const Color border = Color(0xFFE0E0E0);
  static const Color borderDark = Color(0xFFBDBDBD);

  // Order Status Colors
  static const Map<String, Color> orderStatusColors = {
    'pending': Color(0xFFFFC107),
    'confirmed': Color(0xFF17A2B8),
    'preparing': Color(0xFFFF6B35),
    'in delivery': Color(0xFF007BFF),
    'delivered': Color(0xFF28A745),
    'cancelled': Color(0xFFDC3545),
  };

  // Shop Type Colors
  static const Map<String, Color> shopTypeColors = {
    'restaurant': Color(0xFFFF6B35),
    'grocery': Color(0xFF27AE60),
    'pharmacy': Color(0xFF3498DB),
    'tobacco': Color(0xFF95A5A6),
    'drinks': Color(0xFFE74C3C),
    'bakery': Color(0xFFF39C12),
    'butchery': Color(0xFFC0392B),
  };

  // Gradient
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, primaryLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
