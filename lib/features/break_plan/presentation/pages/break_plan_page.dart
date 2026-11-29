import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/plan_steps.dart';
import '../../../../core/services/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_date_formats.dart';
import '../../../../core/widgets/action_group.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/notice_banner.dart';
import '../../../../core/widgets/page_header.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/reveal.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../actual_conditions/presentation/cubit/actual_conditions_args.dart';
import '../../../actual_conditions/presentation/pages/actual_conditions_page.dart';
import '../../../alert_settings/presentation/pages/alert_settings_page.dart';
import '../../../pdf_export/presentation/cubit/daily_brief_args.dart';
import '../../../pdf_export/presentation/pages/daily_brief_page.dart';
import '../../../shift_builder/domain/shift_time.dart';
import '../../../forecast/domain/entities/weather_source.dart';
import '../../../../core/widgets/step_indicator.dart';
import '../../domain/entities/hour_risk.dart';
import '../../domain/entities/plan_schedule.dart';
import '../cubit/break_plan_args.dart';
import '../cubit/break_plan_cubit.dart';
import '../cubit/break_plan_state.dart';
import '../widgets/edit_break_dialog.dart';
import '../widgets/risk_badge.dart';
import '../widgets/schedule_block_tile.dart';

class BreakPlanPage extends StatelessWidget {
  const BreakPlanPage({super.key});

  static Route<void> route(BuildContext context, BreakPlanArgs args) {
    return MaterialPageRoute<void>(
      builder: (_) => BlocProvider<BreakPlanCubit>(
        create: (_) => sl<BreakPlanCubit>(param1: args),
        child: const BreakPlanPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Break plan')),
      body: SafeArea(
        child: BlocConsumer<BreakPlanCubit, BreakPlanState>(
          listenWhen: (previous, current) =>
              current.notice != null && previous.notice != current.notice,
          listener: (context, state) {
            final message = state.notice;
            if (message == null) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(message)),
            );
            context.read<BreakPlanCubit>().consumeNotice();
          },
          builder: (context, state) {
            switch (state.status) {
              case BreakPlanStatus.loading:
                return const Center(child: CircularProgressIndicator());
              case BreakPlanStatus.failed:
                return EmptyState(
                  icon: Icons.error_outline,
                  title: 'The break plan could not be loaded',
                  message: state.errorMessage ?? 'Try again.',
                  action: FilledButton(
                    onPressed: () => context.read<BreakPlanCubit>().load(),
                    child: const Text('Retry'),
                  ),
                );
              case BreakPlanStatus.ready:
                return _PlanContent(state: state);
            }
          },
        ),
      ),
    );
  }
}

class _PlanContent extends StatelessWidget {
  const _PlanContent({required this.state});

  final BreakPlanState state;

  Future<void> _editBreak(BuildContext context, int index) async {
    final cubit = context.read<BreakPlanCubit>();
    final block = state.schedule!.blocks[index];
    final minutes = await showEditBreakDialog(
      context,
      currentMinutes: block.durationMinutes,
      suggestedMinutes: block.suggestedMinutes ?? block.durationMinutes,
    );
    if (minutes != null) cubit.editBreak(index, minutes);
  }

  Future<void> _regenerate(BuildContext context) async {
    final cubit = context.read<BreakPlanCubit>();
    final hasEdits = state.schedule?.blocks.any((block) => block.isEdited) ?? false;
    if (hasEdits) {
      final confirmed = await showConfirmDialog(
        context,
        title: 'Regenerate plan?',
        message: 'Your changes to the breaks will be replaced by new suggestions.',
        confirmLabel: 'Regenerate',
      );
      if (!confirmed) return;
    }
    await cubit.regenerate();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BreakPlanCubit>();
    final schedule = state.schedule!;
    final plan = state.plan;
    final textTheme = Theme.of(context).textTheme;
    final breakNumbers = <int>[];
    var breakCount = 0;
    for (final block in schedule.blocks) {
      if (block.isRest) breakCount++;
      breakNumbers.add(block.isRest ? breakCount : 0);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      children: [
        const StepIndicator(steps: PlanSteps.labels, currentIndex: 2),
        const SizedBox(height: AppSpacing.lg),
        PageHeader(
          title: plan.name,
          lines: [
            if (cubit.siteName != null) cubit.siteName!,
            '${AppDateFormats.date(plan.date)}, ${plan.timeRangeLabel}',
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (state.profileChanged) ...[
          NoticeBanner(
            icon: Icons.sync_problem_outlined,
            message: 'Alert settings changed since this plan was generated.',
            actionLabel: 'Regenerate plan',
            onAction: () => _regenerate(context),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (state.errorMessage != null) ...[
          ErrorBanner(message: state.errorMessage!),
          const SizedBox(height: AppSpacing.md),
        ],
        for (final issue in schedule.issues) ...[
          if (issue.isError)
            ErrorBanner(message: issue.message)
          else
            NoticeBanner(icon: Icons.warning_amber_outlined, message: issue.message),
          const SizedBox(height: AppSpacing.sm),
        ],
        Reveal(
          child: _Summary(
            schedule: schedule,
            weatherSource: state.weatherSource,
            fetchedAt: state.weatherFetchedAt,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const SectionHeader(title: 'Flagged hours'),
        _FlaggedHours(schedule: schedule),
        const SizedBox(height: AppSpacing.lg),
        const SectionHeader(title: 'Timeline'),
        if (schedule.blocks.isEmpty)
          Text(
            'No blocks yet. Add tasks to this plan first.',
            style: textTheme.bodyLarge,
          )
        else
          for (var i = 0; i < schedule.blocks.length; i++)
            Reveal(
              delay: Duration(milliseconds: 30 * (i > 8 ? 8 : i)),
              offset: 10,
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm + 4),
                child: ScheduleBlockTile(
                  block: schedule.blocks[i],
                  breakNumber: schedule.blocks[i].isRest ? breakNumbers[i] : null,
                  onEditBreak: schedule.blocks[i].isRest
                      ? () => _editBreak(context, i)
                      : null,
                ),
              ),
            ),
        if (schedule.prompts.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          const SectionHeader(title: 'Hydration reminders'),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.border),
              borderRadius: AppRadius.large,
            ),
            child: Column(
              children: [
                for (final prompt in schedule.prompts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.water_drop_outlined, size: 18, color: AppColors.primary),
                        const SizedBox(width: AppSpacing.sm + 4),
                        Expanded(
                          child: Text(
                            '${ShiftTime.format(prompt.timeMinutes)}, ${prompt.level.label}: ${prompt.text}',
                            style: textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (state.isSaved)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.sm + 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: StatusPill(
                label: 'This plan is saved',
                tone: PillTone.normal,
                icon: Icons.check_circle_outline,
              ),
            ),
          ),
        PrimaryButton(
          label: 'Save plan',
          isBusy: state.isSaving,
          onPressed: state.canSave ? () => cubit.save() : null,
        ),
        const SizedBox(height: AppSpacing.lg),
        const SectionHeader(title: 'More'),
        ActionGroup(
          rows: [
            ActionRow(
              label: 'Regenerate plan',
              onTap: () => _regenerate(context),
            ),
            ActionRow(
              label: 'Daily brief',
              subtitle: state.isSaved ? null : 'Save the plan to export the brief',
              onTap: state.isSaved
                  ? () => Navigator.of(context).push(
                        DailyBriefPage.route(
                          context,
                          DailyBriefArgs(plan: plan, siteName: cubit.siteName),
                        ),
                      )
                  : null,
            ),
            ActionRow(
              label: 'Forecast vs actual',
              onTap: () => Navigator.of(context).push(
                ActualConditionsPage.route(
                  context,
                  ActualConditionsArgs(plan: plan, siteName: cubit.siteName),
                ),
              ),
            ),
            ActionRow(
              label: 'Alert settings',
              onTap: () => Navigator.of(context).push(
                AlertSettingsPage.route(context, plan.userId),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          AppStrings.planningDisclaimer,
          style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
        ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.schedule,
    required this.weatherSource,
    required this.fetchedAt,
  });

  final PlanSchedule schedule;
  final WeatherSource? weatherSource;
  final DateTime? fetchedAt;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final source = weatherSource;
    final time = fetchedAt;
    Widget metric(String label, String value) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 2),
            Text(value, style: textTheme.headlineMedium),
          ],
        ),
      );
    }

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
          Row(
            children: [
              metric('Work', ShiftTime.duration(schedule.totalWorkMinutes)),
              metric('Breaks', ShiftTime.duration(schedule.totalBreakMinutes)),
              metric('Plan ends', ShiftTime.format(schedule.endMinutes)),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.sm + 4),
            child: Divider(),
          ),
          Text(
            'Shift ends at ${ShiftTime.format(schedule.shiftEndMinutes)}',
            style: textTheme.bodyMedium,
          ),
          if (source != null && time != null)
            Text(
              'Weather: ${source.label}, ${source == WeatherSource.manual ? 'entered' : 'fetched'} ${AppDateFormats.fetchedAt(time)}',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
        ],
      ),
    );
  }
}

class _FlaggedHours extends StatelessWidget {
  const _FlaggedHours({required this.schedule});

  final PlanSchedule schedule;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final flagged = schedule.flaggedHours;
    final hasData = schedule.hourRisks.any((risk) => risk.hasData);
    if (!hasData) {
      return Text(
        'Hours cannot be rated without weather data.',
        style: textTheme.bodyLarge,
      );
    }
    if (flagged.isEmpty) {
      return const StatusPill(
        label: 'No hours reach your caution levels',
        tone: PillTone.normal,
        icon: Icons.check_circle_outline,
      );
    }
    return Column(
      children: [for (final risk in flagged) _FlaggedHourTile(risk: risk)],
    );
  }
}

class _FlaggedHourTile extends StatelessWidget {
  const _FlaggedHourTile({required this.risk});

  final HourRisk risk;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final start = risk.hour.hour * 60;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: AppRadius.large,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${ShiftTime.format(start)} to ${ShiftTime.format(start + 60)}',
                  style: textTheme.titleMedium,
                ),
              ),
              RiskBadge(level: risk.level),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final reason in risk.reasons)
            Text(
              reason,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
        ],
      ),
    );
  }
}
