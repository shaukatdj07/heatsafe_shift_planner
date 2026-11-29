import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_date_formats.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../alert_settings/presentation/pages/alert_settings_page.dart';
import '../../../sites/domain/entities/site.dart';
import '../../domain/entities/forecast_snapshot.dart';
import '../../domain/entities/hourly_forecast.dart';
import '../../domain/entities/weather_condition.dart';
import '../../domain/entities/weather_source.dart';
import '../cubit/forecast_cubit.dart';
import '../cubit/forecast_state.dart';

class HourlyConditionsPage extends StatelessWidget {
  const HourlyConditionsPage({required this.site, super.key});

  final Site site;

  static Route<void> route(BuildContext context, Site site) {
    final cubit = context.read<ForecastCubit>();
    return MaterialPageRoute<void>(
      builder: (_) => BlocProvider<ForecastCubit>.value(
        value: cubit,
        child: HourlyConditionsPage(site: site),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hourly conditions')),
      body: SafeArea(
        child: BlocBuilder<ForecastCubit, ForecastState>(
          builder: (context, state) {
            final snapshot = state.activeSnapshot;
            if (snapshot == null) {
              return const EmptyState(
                icon: Icons.cloud_off_outlined,
                title: 'No weather data',
                message: 'Load a forecast or enter weather manually first.',
              );
            }
            return _HourlyTable(site: site, snapshot: snapshot);
          },
        ),
      ),
    );
  }
}

class _HourlyTable extends StatelessWidget {
  const _HourlyTable({required this.site, required this.snapshot});

  final Site site;
  final ForecastSnapshot snapshot;

  List<Object> get _items {
    final items = <Object>[];
    DateTime? currentDay;
    for (final hour in snapshot.hours) {
      final day = DateTime(hour.time.year, hour.time.month, hour.time.day);
      if (currentDay != day) {
        items.add(day);
        currentDay = day;
      }
      items.add(hour);
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final items = _items;
    final isManual = snapshot.source == WeatherSource.manual;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(site.name, style: textTheme.headlineMedium),
                    Text(
                      '${isManual ? 'Entered' : 'Fetched'} ${AppDateFormats.fetchedAt(snapshot.fetchedAt)}',
                      style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              StatusPill(
                label: snapshot.source.label,
                tone: isManual ? PillTone.caution : PillTone.neutral,
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.border),
              borderRadius: AppRadius.large,
            ),
            child: Column(
              children: [
                const _HeaderRow(),
                Expanded(
                  child: ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      if (item is DateTime) return _DayHeader(day: item);
                      return _HourRow(hour: item as HourlyForecast);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                AlertSettingsPage.route(context, site.userId),
              ),
              icon: const Icon(Icons.tune),
              label: const Text('Alert settings'),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Text(
            isManual ? 'Values entered manually.' : AppStrings.weatherAttribution,
            style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
          ),
        ),
      ],
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
          letterSpacing: 0.6,
        );
    return Container(
      color: AppColors.surfaceStrong,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      child: Row(
        children: [
          Expanded(flex: 2, child: Text('HOUR', style: style)),
          Expanded(flex: 2, child: Text('\u00B0C', style: style)),
          Expanded(flex: 2, child: Text('RH %', style: style)),
          Expanded(flex: 3, child: Text('WIND KM/H', style: style)),
          Expanded(flex: 4, child: Text('CONDITION', style: style)),
        ],
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.primarySoft,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Text(
        AppDateFormats.day(day),
        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.primary),
      ),
    );
  }
}

class _HourRow extends StatelessWidget {
  const _HourRow({required this.hour});

  final HourlyForecast hour;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              AppDateFormats.hour(hour.time),
              style: style?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(flex: 2, child: Text(hour.temperature.toStringAsFixed(1), style: style)),
          Expanded(flex: 2, child: Text(hour.humidity.toStringAsFixed(0), style: style)),
          Expanded(flex: 3, child: Text(hour.windSpeed.toStringAsFixed(1), style: style)),
          Expanded(
            flex: 4,
            child: Text(
              hour.weatherCode == null
                  ? 'Manual'
                  : WeatherCondition.describe(hour.weatherCode),
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}
