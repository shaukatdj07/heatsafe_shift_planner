import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/services/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_date_formats.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/action_group.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/notice_banner.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/reveal.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../../../shift_builder/presentation/cubit/shift_builder_args.dart';
import '../../../shift_builder/presentation/pages/shift_builder_page.dart';
import '../../../sites/domain/entities/site.dart';
import '../../domain/entities/forecast_snapshot.dart';
import '../../domain/entities/weather_source.dart';
import '../cubit/forecast_cubit.dart';
import '../cubit/forecast_state.dart';
import '../widgets/summary_grid.dart';
import 'hourly_conditions_page.dart';
import 'manual_weather_page.dart';

class ForecastOverviewPage extends StatelessWidget {
  const ForecastOverviewPage({required this.site, super.key});

  final Site site;

  static Route<void> route(BuildContext context, Site site) {
    return MaterialPageRoute<void>(
      builder: (_) => BlocProvider<ForecastCubit>(
        create: (_) => sl<ForecastCubit>(param1: site),
        child: ForecastOverviewPage(site: site),
      ),
    );
  }

  Future<void> _openManual(BuildContext context) async {
    final cubit = context.read<ForecastCubit>();
    final saved = await Navigator.of(context)
        .push<bool>(ManualWeatherPage.route(context, site));
    if (saved == true) {
      await cubit.reloadCache(prefer: WeatherSource.manual);
    }
  }

  Future<void> _openShiftBuilder(
    BuildContext context,
    WeatherSource source,
  ) async {
    final saved = await Navigator.of(context).push<ShiftPlan>(
      ShiftBuilderPage.route(
        context,
        ShiftBuilderArgs(site: site, preferredSource: source),
      ),
    );
    if (saved != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Draft saved.')),
      );
    }
  }

  Future<void> _confirmClearManual(BuildContext context) async {
    final cubit = context.read<ForecastCubit>();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Clear manual data?',
      message: 'The weather values you entered for this site will be removed.',
      confirmLabel: 'Clear',
    );
    if (confirmed) await cubit.clearManual();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forecast')),
      body: SafeArea(
        child: BlocBuilder<ForecastCubit, ForecastState>(
          builder: (context, state) {
            if (state.status == ForecastStatus.loading) {
              return const Center(child: CircularProgressIndicator());
            }
            final snapshot = state.activeSnapshot;
            if (snapshot == null) return _buildUnavailable(context, state);
            return _buildContent(context, state, snapshot);
          },
        ),
      ),
    );
  }

  Widget _buildUnavailable(BuildContext context, ForecastState state) {
    final message = state.errorMessage ??
        (state.isOffline
            ? 'There is no internet connection and no saved forecast for this site.'
            : 'No forecast has been loaded for this site yet.');
    return EmptyState(
      icon: Icons.cloud_off_outlined,
      title: 'Forecast unavailable',
      message: message,
      action: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            onPressed: () => context.read<ForecastCubit>().refresh(),
            child: const Text('Retry'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: () => _openManual(context),
            child: const Text('Enter weather manually'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ForecastState state,
    ForecastSnapshot snapshot,
  ) {
    final cubit = context.read<ForecastCubit>();
    final textTheme = Theme.of(context).textTheme;
    final isManual = snapshot.source == WeatherSource.manual;
    final fetched = AppDateFormats.fetchedAt(snapshot.fetchedAt);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      children: [
        Reveal(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(site.name, style: textTheme.headlineMedium),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  const Icon(Icons.place_outlined, size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    '${site.latitude.toStringAsFixed(4)}, ${site.longitude.toStringAsFixed(4)}',
                    style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (state.errorMessage != null) ...[
          ErrorBanner(
            message: state.errorMessage!,
            actionLabel: 'Retry',
            onAction: cubit.refresh,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (state.isOffline && !isManual) ...[
          NoticeBanner(
            icon: Icons.cloud_off_outlined,
            message: 'Offline. Showing forecast data from $fetched.',
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (state.isStale && !isManual) ...[
          const NoticeBanner(
            icon: Icons.history,
            message:
                'This forecast is more than 24 hours old. Refresh it when you are online.',
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (state.hasBothSources) ...[
          SegmentedButton<WeatherSource>(
            segments: const [
              ButtonSegment(
                value: WeatherSource.openMeteo,
                label: Text('Open-Meteo'),
              ),
              ButtonSegment(value: WeatherSource.manual, label: Text('Manual')),
            ],
            selected: {state.activeSource},
            onSelectionChanged: (selection) =>
                cubit.selectSource(selection.first),
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: AppColors.primarySoft,
              selectedForegroundColor: AppColors.primary,
              shape: const RoundedRectangleBorder(borderRadius: AppRadius.medium),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.border),
            borderRadius: AppRadius.large,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isManual ? 'Entered' : 'Forecast fetched',
                      style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                    ),
                    Text(fetched, style: textTheme.titleMedium),
                  ],
                ),
              ),
              StatusPill(
                label: snapshot.source.label,
                tone: isManual ? PillTone.caution : PillTone.neutral,
                icon: isManual ? Icons.edit_outlined : Icons.cloud_done_outlined,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const SectionHeader(title: 'Daily summary'),
        SummaryGrid(snapshot: snapshot),
        const SizedBox(height: AppSpacing.sm + 4),
        Text(
          isManual
              ? 'Values entered manually. They are not from a weather service.'
              : AppStrings.weatherAttribution,
          style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
        ),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: 'Next: build a shift',
          icon: Icons.arrow_forward,
          onPressed: () => _openShiftBuilder(context, state.activeSource),
        ),
        const SizedBox(height: AppSpacing.lg),
        const SectionHeader(title: 'Weather tools'),
        ActionGroup(
          rows: [
            ActionRow(
              icon: Icons.refresh,
              label: state.isRefreshing ? 'Refreshing' : 'Refresh forecast',
              onTap: state.isRefreshing ? null : cubit.refresh,
            ),
            ActionRow(
              icon: Icons.table_rows_outlined,
              label: 'View hourly conditions',
              onTap: () => Navigator.of(context)
                  .push(HourlyConditionsPage.route(context, site)),
            ),
            ActionRow(
              icon: Icons.edit_note,
              label: 'Enter weather manually',
              onTap: () => _openManual(context),
            ),
            if (state.manualSnapshot != null)
              ActionRow(
                icon: Icons.delete_outline,
                label: 'Clear manual data',
                onTap: () => _confirmClearManual(context),
              ),
          ],
        ),
      ],
    );
  }
}
