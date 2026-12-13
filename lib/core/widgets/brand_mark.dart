import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({this.size = 96, this.onDark = false, super.key});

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
    shape: BoxShape.circle,
    border: Border.all(
      color: foreground,
      width: size * 0.04,
    ),
  ),
  child: ClipOval(
    child: Image.asset(
      'assets/icon/app_icon_foreground.png',
      fit: BoxFit.cover,
    ),
  ),
),

        ],
      ),
    );
  }
}
