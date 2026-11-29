import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/services/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_date_formats.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/page_header.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/reveal.dart';
import '../../../../core/widgets/step_indicator.dart';
import '../../../break_plan/presentation/cubit/break_plan_args.dart';
import '../../../break_plan/presentation/pages/break_plan_page.dart';
import '../../../forecast/domain/entities/weather_source.dart';
import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../../../shift_builder/domain/shift_time.dart';
import '../../../../core/constants/plan_steps.dart';
import '../../domain/entities/plan_task.dart';
import '../../domain/validators/task_validators.dart';
import '../cubit/task_planner_cubit.dart';
import '../cubit/task_planner_state.dart';
import '../widgets/task_tile.dart';
import 'task_form_page.dart';

class TaskPlannerPage extends StatelessWidget {
  const TaskPlannerPage({
    required this.plan,
    this.siteName,
    this.preferredSource = WeatherSource.openMeteo,
    super.key,
  });

  final ShiftPlan plan;
  final String? siteName;
  final WeatherSource preferredSource;

  static Route<void> route(
    BuildContext context,
    ShiftPlan plan, {
    String? siteName,
    WeatherSource preferredSource = WeatherSource.openMeteo,
  }) {
    return MaterialPageRoute<void>(
      builder: (_) => BlocProvider<TaskPlannerCubit>(
        create: (_) => sl<TaskPlannerCubit>(param1: plan),
        child: TaskPlannerPage(
          plan: plan,
          siteName: siteName,
          preferredSource: preferredSource,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, PlanTask task) async {
    final cubit = context.read<TaskPlannerCubit>();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete task?',
      message: 'Delete "${task.name}" from this plan?',
      confirmLabel: 'Delete',
    );
    if (confirmed) await cubit.deleteTask(task.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Task planner')),
      body: SafeArea(
        child: BlocConsumer<TaskPlannerCubit, TaskPlannerState>(
          listenWhen: (previous, current) =>
              current.notice != null && previous.notice != current.notice,
          listener: (context, state) {
            final message = state.notice;
            if (message == null) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(message)),
            );
            context.read<TaskPlannerCubit>().consumeNotice();
          },
          builder: (context, state) {
            switch (state.status) {
              case TaskPlannerStatus.loading:
                return const Center(child: CircularProgressIndicator());
              case TaskPlannerStatus.failed:
                return EmptyState(
                  icon: Icons.error_outline,
                  title: 'Tasks could not be loaded',
                  message: state.errorMessage ?? 'Try again.',
                  action: FilledButton(
                    onPressed: () => context.read<TaskPlannerCubit>().load(),
                    child: const Text('Retry'),
                  ),
                );
              case TaskPlannerStatus.loaded:
                return _buildLoaded(context, state);
            }
          },
        ),
      ),
    );
  }

  Widget _buildLoaded(BuildContext context, TaskPlannerState state) {
    final cubit = context.read<TaskPlannerCubit>();
    final textTheme = Theme.of(context).textTheme;
    final shiftMinutes = plan.durationMinutes;
    final remaining = shiftMinutes - state.totalMinutes;
    final canAdd = remaining >= TaskValidators.minDurationMinutes;

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.xl),
      children: [
        const StepIndicator(steps: PlanSteps.labels, currentIndex: 1),
        const SizedBox(height: AppSpacing.lg),
        PageHeader(
          title: plan.name,
          lines: ['${AppDateFormats.date(plan.date)}, ${plan.timeRangeLabel}'],
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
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
                'Planned: ${ShiftTime.duration(state.totalMinutes)} of ${ShiftTime.duration(shiftMinutes)}',
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: 0,
                    end: shiftMinutes == 0
                        ? 0.0
                        : (state.totalMinutes / shiftMinutes).clamp(0.0, 1.0).toDouble(),
                  ),
                  duration: AppMotion.slow,
                  curve: AppMotion.emphasized,
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 8,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                remaining > 0
                    ? 'Time left in the shift: ${ShiftTime.duration(remaining)}'
                    : 'The shift is fully planned.',
                style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (state.errorMessage != null) ...[
          ErrorBanner(message: state.errorMessage!),
          const SizedBox(height: AppSpacing.md),
        ],
        if (state.tasks.isEmpty)
          const AppCard(
            child: Row(
              children: [
                SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text('No tasks yet. Add the tasks planned for this shift.'),
                ),
              ],
            ),
          )
        else
          for (var i = 0; i < state.tasks.length; i++)
            Reveal(
              delay: Duration(milliseconds: 35 * (i > 6 ? 6 : i)),
              offset: 10,
              child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm + 4),
              child: TaskTile(
                task: state.tasks[i],
                position: i + 1,
                isFirst: i == 0,
                isLast: i == state.tasks.length - 1,
                onMoveUp: () => cubit.moveTask(i, -1),
                onMoveDown: () => cubit.moveTask(i, 1),
                onEdit: () => Navigator.of(context).push(
                  TaskFormPage.route(context, plan: plan, task: state.tasks[i]),
                ),
                onDelete: () => _confirmDelete(context, state.tasks[i]),
              ),
            ),
            ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton.icon(
          onPressed: canAdd
              ? () => Navigator.of(context).push(
                    TaskFormPage.route(context, plan: plan),
                  )
              : null,
          label: const Text('Add task'),
        ),
        const SizedBox(height: AppSpacing.sm),
        PrimaryButton(
          label: 'Next: break plan',
          onPressed: state.tasks.isEmpty
              ? null
              : () => Navigator.of(context).push(
                    BreakPlanPage.route(
                      context,
                      BreakPlanArgs(
                        plan: plan,
                        siteName: siteName,
                        preferredSource: preferredSource,
                      ),
                    ),
                  ),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
