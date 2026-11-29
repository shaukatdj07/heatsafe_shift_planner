import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/number_text.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/status_pill.dart';
import '../cubit/alert_settings_cubit.dart';
import '../cubit/alert_settings_state.dart';
import '../pages/alert_settings_page.dart';

class AlertSummaryCard extends StatelessWidget {
  const AlertSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return BlocBuilder<AlertSettingsCubit, AlertSettingsState>(
      builder: (context, state) {
        final profile = state.profile;
        if (state.status == AlertSettingsStatus.loading) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (profile == null) {
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: ErrorBanner(
              message: state.errorMessage ?? 'Alert settings could not be loaded.',
              actionLabel: 'Retry',
              onAction: () => context.read<AlertSettingsCubit>().load(),
            ),
          );
        }
        return InkWell(
          borderRadius: AppRadius.large,
          onTap: () => Navigator.of(context).push(
            AlertSettingsPage.route(context, profile.userId),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(profile.policyName, style: textTheme.titleMedium),
                    ),
                    Text(
                      'Edit',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.textTertiary),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm + 4),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    StatusPill(
                      tone: PillTone.caution,
                      label:
                          'Caution ${NumberText.compact(profile.temperatureCaution)} \u00B0C',
                    ),
                    StatusPill(
                      tone: PillTone.high,
                      label:
                          'High ${NumberText.compact(profile.temperatureHigh)} \u00B0C',
                    ),
                    StatusPill(
                      label:
                          'Humidity ${NumberText.compact(profile.humidityCaution)} %',
                    ),
                    StatusPill(
                      label: 'Wind ${NumberText.compact(profile.windLimit)} km/h',
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm + 4),
                Text(
                  'Example values, not a standard.',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
