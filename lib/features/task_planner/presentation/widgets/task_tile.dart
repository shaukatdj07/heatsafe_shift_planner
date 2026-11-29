import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../shift_builder/domain/shift_time.dart';
import '../../domain/entities/effort_level.dart';
import '../../domain/entities/plan_task.dart';

class TaskTile extends StatelessWidget {
  const TaskTile({
    required this.task,
    required this.position,
    required this.isFirst,
    required this.isLast,
    required this.onEdit,
    required this.onDelete,
    required this.onMoveUp,
    required this.onMoveDown,
    super.key,
  });

  final PlanTask task;
  final int position;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;

  PillTone get _tone {
    switch (task.effort) {
      case EffortLevel.light:
        return PillTone.normal;
      case EffortLevel.moderate:
        return PillTone.caution;
      case EffortLevel.heavy:
        return PillTone.high;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final secondary = textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final window = task.window;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$position',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 4),
              Expanded(
                child: Text(task.name, style: textTheme.titleMedium),
              ),
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: StatusPill(label: task.effort.label, tone: _tone),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.only(left: 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Duration: ${ShiftTime.duration(task.durationMinutes)}', style: secondary),
                Text(
                  window == null
                      ? 'No preferred start window'
                      : 'Start between ${window.label}',
                  style: secondary,
                ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                tooltip: 'Move ${task.name} up',
                icon: const Icon(Icons.arrow_upward),
                onPressed: isFirst ? null : onMoveUp,
              ),
              IconButton(
                tooltip: 'Move ${task.name} down',
                icon: const Icon(Icons.arrow_downward),
                onPressed: isLast ? null : onMoveDown,
              ),
              IconButton(
                tooltip: 'Edit ${task.name}',
                icon: const Icon(Icons.edit_outlined),
                onPressed: onEdit,
              ),
              IconButton(
                tooltip: 'Delete ${task.name}',
                icon: const Icon(Icons.delete_outline),
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
