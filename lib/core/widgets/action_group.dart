import 'package:flutter/material.dart';

import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';

class ActionRow {
  const ActionRow({
     this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
  });

  final IconData? icon;
  final String label;
  final VoidCallback? onTap;
  final String? subtitle;
}

class ActionGroup extends StatelessWidget {
  const ActionGroup({required this.rows, super.key});

  final List<ActionRow> rows;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: AppRadius.large,
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(),
            InkWell(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(i == 0 ? AppRadius.lg : 0),
                bottom: Radius.circular(i == rows.length - 1 ? AppRadius.lg : 0),
              ),
              onTap: rows[i].onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.md - 2,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            rows[i].label,
                            style: textTheme.titleMedium?.copyWith(
                              color: rows[i].onTap == null
                                  ? AppColors.textTertiary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          if (rows[i].subtitle != null)
                            Text(
                              rows[i].subtitle!,
                              style: textTheme.bodySmall
                                  ?.copyWith(color: AppColors.textSecondary),
                            ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.textTertiary),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
