import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'status_banner.dart';

class ErrorBanner extends StatelessWidget {
  const ErrorBanner({
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return StatusBanner(
      icon: Icons.error_outline,
      message: message,
      background: AppColors.errorSurface,
      accent: AppColors.highCaution,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}
