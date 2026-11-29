import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';

enum PillTone { neutral, normal, caution, high }

class StatusPill extends StatelessWidget {
  const StatusPill({
    required this.label,
    this.tone = PillTone.neutral,
    this.icon,
    super.key,
  });

  final String label;
  final PillTone tone;
  final IconData? icon;

  Color get _foreground {
    switch (tone) {
      case PillTone.neutral:
        return AppColors.primary;
      case PillTone.normal:
        return AppColors.normal;
      case PillTone.caution:
        return AppColors.caution;
      case PillTone.high:
        return AppColors.highCaution;
    }
  }

  Color get _background {
    switch (tone) {
      case PillTone.neutral:
        return AppColors.primarySoft;
      case PillTone.normal:
        return AppColors.normalSurface;
      case PillTone.caution:
        return AppColors.cautionSurface;
      case PillTone.high:
        return AppColors.errorSurface;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: AppRadius.small,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: _foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: _foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
