import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../shift_builder/domain/shift_time.dart';
import '../../domain/entities/risk_level.dart';
import '../../domain/entities/schedule_block.dart';
import 'risk_badge.dart';

class ScheduleBlockTile extends StatelessWidget {
  const ScheduleBlockTile({
    required this.block,
    this.breakNumber,
    this.onEditBreak,
    super.key,
  });

  final ScheduleBlock block;
  final int? breakNumber;
  final VoidCallback? onEditBreak;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final secondary = textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final isRest = block.isRest;
    final title = isRest
        ? 'Break (${ShiftTime.duration(block.durationMinutes)})'
        : '${block.taskName ?? 'Work'}${block.effort == null ? '' : ', ${block.effort!.label}'}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 54,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ShiftTime.format(block.startMinutes),
                  style: textTheme.titleMedium,
                ),
                Text(
                  ShiftTime.format(block.endMinutes),
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: isRest ? AppColors.primarySoft : AppColors.surface,
              border: Border.all(
                color: isRest ? AppColors.primarySoft : AppColors.border,
              ),
              borderRadius: AppRadius.large,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isRest ? Icons.free_breakfast_outlined : Icons.construction_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: Text(title, style: textTheme.titleMedium)),
                    if (isRest && onEditBreak != null)
                      IconButton(
                        tooltip: 'Edit break ${breakNumber ?? ''}'.trim(),
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: onEditBreak,
                      ),
                  ],
                ),
                if (block.risk != RiskLevel.normal) ...[
                  const SizedBox(height: AppSpacing.xs),
                  RiskBadge(level: block.risk),
                ],
                if (isRest && block.reason != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.md),
                    child: Text(block.reason!, style: secondary),
                  ),
                ],
                if (isRest && block.isEdited) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Edited. Your rules suggested ${block.suggestedMinutes ?? block.durationMinutes} min.',
                    style: secondary?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
                if (isRest && block.hydrationPrompt != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.water_drop_outlined, size: 16, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.md),
                          child: Text('Hydration: ${block.hydrationPrompt}', style: secondary),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
