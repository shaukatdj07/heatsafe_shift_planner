import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'status_banner.dart';

class NoticeBanner extends StatelessWidget {
  const NoticeBanner({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return StatusBanner(
      icon: icon,
      message: message,
      background: AppColors.cautionSurface,
      accent: AppColors.caution,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}
