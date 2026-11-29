import 'package:flutter/material.dart';

import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';

class PageHeader extends StatelessWidget {
  const PageHeader({
    required this.title,
    this.lines = const [],
    super.key,
  });

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: textTheme.headlineMedium),
        if (lines.isNotEmpty) const SizedBox(height: AppSpacing.xs),
        for (final line in lines)
          Text(
            line,
            style: textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
      ],
    );
  }
}
