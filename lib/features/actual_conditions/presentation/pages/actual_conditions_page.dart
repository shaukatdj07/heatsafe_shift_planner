import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/services/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_date_formats.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/page_header.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/reveal.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../forecast/domain/entities/weather_source.dart';
import '../cubit/actual_conditions_args.dart';
import '../cubit/actual_conditions_cubit.dart';
import '../cubit/actual_conditions_state.dart';
import '../widgets/comparison_summary.dart';
import '../widgets/hour_entry_card.dart';
import '../widgets/tolerance_dialog.dart';

class ActualConditionsPage extends StatelessWidget {
  const ActualConditionsPage({super.key});

  static Route<void> route(BuildContext context, ActualConditionsArgs args) {
    return MaterialPageRoute<void>(
      builder: (_) => BlocProvider<ActualConditionsCubit>(
        create: (_) => sl<ActualConditionsCubit>(param1: args),
        child: const ActualConditionsPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forecast vs actual')),
      body: SafeArea(
        child: BlocConsumer<ActualConditionsCubit, ActualConditionsState>(
          listenWhen: (previous, current) =>
              current.notice != null && previous.notice != current.notice,
          listener: (context, state) {
            final message = state.notice;
            if (message == null) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(message)),
            );
            context.read<ActualConditionsCubit>().consumeNotice();
          },
          builder: (context, state) {
            switch (state.status) {
              case ActualConditionsStatus.loading:
                return const Center(child: CircularProgressIndicator());
              case ActualConditionsStatus.failed:
                return EmptyState(
                  icon: Icons.error_outline,
                  title: 'Actual conditions could not be loaded',
                  message: state.errorMessage ?? 'Try again.',
                  action: FilledButton(
                    onPressed: () => context.read<ActualConditionsCubit>().load(),
                    child: const Text('Retry'),
                  ),
                );
              case ActualConditionsStatus.ready:
                return _Content(state: state);
            }
          },
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.state});

  final ActualConditionsState state;

  Future<void> _editTolerance(BuildContext context) async {
    final cubit = context.read<ActualConditionsCubit>();
    final updated = await showToleranceDialog(context, state.tolerance);
    if (updated == null) return;
    await cubit.updateTolerance(updated);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ActualConditionsCubit>();
    final plan = state.plan;
    final forecast = state.forecast;
    final textTheme = Theme.of(context).textTheme;
    final secondary = textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.xl),
      children: [
        PageHeader(
          title: plan.name,
          lines: [
            if (cubit.siteName != null) cubit.siteName!,
            '${AppDateFormats.date(plan.date)}, ${plan.timeRangeLabel}',
          ],
        ),
        if (forecast != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: StatusPill(
              label:
                  '${forecast.source.label}, ${forecast.source == WeatherSource.manual ? 'entered' : 'fetched'} ${AppDateFormats.fetchedAt(forecast.fetchedAt)}',
              tone: forecast.source == WeatherSource.manual
                  ? PillTone.caution
                  : PillTone.neutral,
              icon: Icons.cloud_done_outlined,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        if (state.errorMessage != null) ...[
          ErrorBanner(message: state.errorMessage!),
          const SizedBox(height: AppSpacing.md),
        ],
        Reveal(
          child: ComparisonSummary(
            result: state.result,
            tolerance: state.tolerance,
            onEditTolerance: () => _editTolerance(context),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const SectionHeader(title: 'Observed conditions'),
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm + 4),
          child: Text(
            'Enter what you measured for each hour. Leave an hour empty to skip it.',
            style: secondary,
          ),
        ),
        for (var i = 0; i < state.drafts.length; i++)
          HourEntryCard(
            key: ValueKey(state.drafts[i].hourMinutes),
            initial: state.drafts[i],
            comparison: state.result.hours[i],
            onChanged: (field, value) =>
                cubit.setValue(state.drafts[i].hourMinutes, field, value),
          ),
        const SizedBox(height: AppSpacing.md),
        PrimaryButton(
          label: 'Save actual conditions',
          icon: Icons.save_outlined,
          isBusy: state.isSaving,
          onPressed: state.canSave ? () => cubit.save() : null,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Differences are actual minus forecast. Observations are your own records and are not a medical or heat stress assessment.',
          style: secondary,
        ),
        if (forecast != null && forecast.source == WeatherSource.openMeteo)
          Text(AppStrings.weatherAttribution, style: secondary),
      ],
    );
  }
}
