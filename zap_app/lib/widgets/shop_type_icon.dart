import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../utils/colors.dart';
import '../utils/helpers.dart';
import '../providers/restaurant_provider.dart';

class ShopTypeIcon extends StatefulWidget {
  final String shopType;

  const ShopTypeIcon({Key? key, required this.shopType}) : super(key: key);

  @override
  State<ShopTypeIcon> createState() => _ShopTypeIconState();
}

class _ShopTypeIconState extends State<ShopTypeIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Color?> _bgColorAnimation;
  late Animation<Color?> _iconColorAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _setupAnimations();
  }

  void _setupAnimations() {
    final color =
        AppColors.shopTypeColors[widget.shopType.toLowerCase()] ??
        AppColors.primary;

    _bgColorAnimation = ColorTween(
      begin: color.withOpacity(0.1),
      end: color,
    ).animate(_controller);

    _iconColorAnimation = ColorTween(
      begin: color,
      end: Colors.white,
    ).animate(_controller);
  }

  @override
  void didUpdateWidget(covariant ShopTypeIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shopType != widget.shopType) {
      _setupAnimations();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RestaurantProvider>(
      builder: (context, provider, _) {
        final isSelected = provider.selectedShopType == widget.shopType;

        if (isSelected) {
          _controller.forward();
        } else {
          _controller.reverse();
        }

        final color =
            AppColors.shopTypeColors[widget.shopType.toLowerCase()] ??
            AppColors.primary;

        return GestureDetector(
          onTap: () {
            provider.filterByShopType(widget.shopType);
          },
          child: AnimatedBuilder(
            animation: _controller,
            builder: (_, __) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: _bgColorAnimation.value,
                      borderRadius: BorderRadius.circular(isSelected ? 20 : 16),
                      border: Border.all(
                        color: isSelected ? (color) : color.withOpacity(0.3),
                        width: isSelected ? 2 : 1.5,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: color.withOpacity(0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : [],
                    ),
                    child: Icon(
                      Helpers.getShopTypeIcon(widget.shopType),
                      color: _iconColorAnimation.value,
                      size: isSelected ? 30 : 28,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.shopType[0].toUpperCase() +
                        widget.shopType.substring(1),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: isSelected ? color : AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
