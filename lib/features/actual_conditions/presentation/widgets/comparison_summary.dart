import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/number_text.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../domain/entities/condition_tolerance.dart';
import '../../domain/entities/hour_comparison.dart';

class ComparisonSummary extends StatelessWidget {
  const ComparisonSummary({
    required this.result,
    required this.tolerance,
    required this.onEditTolerance,
    super.key,
  });

  final ComparisonResult result;
  final ConditionTolerance tolerance;
  final VoidCallback onEditTolerance;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final secondary = textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final exceeding = result.exceedingHours;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: AppRadius.large,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${result.recordedHours} of ${result.hours.length} hours recorded',
            style: textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (result.hasForecast)
            StatusPill(
              label: exceeding == 0
                  ? 'No hour is above tolerance'
                  : exceeding == 1
                      ? '1 hour is above tolerance'
                      : '$exceeding hours are above tolerance',
              tone: exceeding == 0 ? PillTone.normal : PillTone.caution,
              icon: exceeding == 0
                  ? Icons.check_circle_outline
                  : Icons.warning_amber_outlined,
            )
          else
            Text(
              'No forecast is saved for this site and date, so differences cannot be calculated.',
              style: textTheme.bodyLarge,
            ),
          const SizedBox(height: AppSpacing.md),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tolerance: \u00B1${NumberText.compact(tolerance.temperature)} \u00B0C, \u00B1${NumberText.compact(tolerance.humidity)} %, \u00B1${NumberText.compact(tolerance.wind)} km/h',
                  style: secondary,
                ),
              ),
              TextButton(
                onPressed: onEditTolerance,
                child: const Text('Edit'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
