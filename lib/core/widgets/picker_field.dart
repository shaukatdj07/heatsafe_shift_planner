import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';
import 'pressable.dart';

class PickerField extends StatelessWidget {
  const PickerField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.errorText,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      enabled: onTap != null,
      scale: 0.99,
      child: InkWell(
        borderRadius: AppRadius.medium,
        onTap: onTap,
        child: InputDecorator(
          isEmpty: false,
          decoration: InputDecoration(
            labelText: label,
            errorText: errorText,
            enabled: onTap != null,
            prefixIcon: Icon(icon),
            suffixIcon: const Icon(Icons.expand_more),
          ),
          child: Text(
            value,
            style: AppTextStyles.body.copyWith(
              color: onTap == null ? AppColors.textTertiary : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
