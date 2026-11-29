import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_date_formats.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sync_label.dart';
import '../../../../domain/entities/sync_status.dart';
import '../../../shift_builder/domain/entities/plan_status.dart';
import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../../../shift_builder/domain/shift_time.dart';
import 'plan_action.dart';

class PlanTile extends StatelessWidget {
  const PlanTile({
    required this.plan,
    required this.onAction,
    super.key,
  });

  final ShiftPlan plan;
  final ValueChanged<PlanAction> onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final secondary = textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final isFinal = plan.status == PlanStatus.finalized;
    return AppCard(
      onTap: () => onAction(PlanAction.open),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        plan.name,
                        style: textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    StatusPill(
                      label: plan.status.label,
                      tone: isFinal ? PillTone.normal : PillTone.neutral,
                      icon: isFinal ? Icons.lock_outline : Icons.edit_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Text(AppDateFormats.date(plan.date), style: secondary),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(Icons.schedule, size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Text(
                      '${plan.timeRangeLabel} (${ShiftTime.duration(plan.durationMinutes)})',
                      style: secondary,
                    ),
                  ],
                ),
                if (plan.syncStatus != SyncStatus.synced) ...[
                  const SizedBox(height: AppSpacing.sm),
                  SyncLabel(status: plan.syncStatus),
                ],
              ],
            ),
          ),
          PopupMenuButton<PlanAction>(
            tooltip: 'Actions for ${plan.name}',
            icon: const Icon(Icons.more_vert),
            onSelected: onAction,
            itemBuilder: (context) => [
              const PopupMenuItem<PlanAction>(
                value: PlanAction.open,
                child: Text('Open'),
              ),
              const PopupMenuItem<PlanAction>(
                value: PlanAction.duplicate,
                child: Text('Duplicate'),
              ),
              const PopupMenuItem<PlanAction>(
                value: PlanAction.actuals,
                child: Text('Forecast vs actual'),
              ),
              const PopupMenuItem<PlanAction>(
                value: PlanAction.export,
                child: Text('Export brief'),
              ),
              PopupMenuItem<PlanAction>(
                value: isFinal ? PlanAction.reopen : PlanAction.finalize,
                child: Text(isFinal ? 'Reopen as draft' : 'Mark as final'),
              ),
              const PopupMenuItem<PlanAction>(
                value: PlanAction.delete,
                child: Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
