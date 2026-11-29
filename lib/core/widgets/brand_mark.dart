import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({this.size = 72, this.onDark = false, super.key});

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final background = onDark ? AppColors.onPrimary : AppColors.primary;
    final foreground = onDark ? AppColors.primary : AppColors.onPrimary;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(size * 0.3),
            ),
            child: Icon(Icons.device_thermostat, size: size * 0.56, color: foreground),
          ),
          Positioned(
            right: -size * 0.04,
            top: -size * 0.04,
            child: Container(
              width: size * 0.26,
              height: size * 0.26,
              decoration: BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: onDark ? AppColors.primary : AppColors.background,
                  width: size * 0.04,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
