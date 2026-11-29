import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/reveal.dart';
import '../../domain/entities/forecast_snapshot.dart';

class SummaryGrid extends StatelessWidget {
  const SummaryGrid({required this.snapshot, super.key});

  final ForecastSnapshot snapshot;

  static String _format(double? value) =>
      value == null ? '-' : value.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final stats = [
      _Stat('Max temperature', _format(snapshot.maxTemperature), '\u00B0C', Icons.arrow_upward),
      _Stat('Min temperature', _format(snapshot.minTemperature), '\u00B0C', Icons.arrow_downward),
      _Stat('Peak humidity', _format(snapshot.peakHumidity), '%', Icons.water_drop_outlined),
      _Stat('Max wind speed', _format(snapshot.maxWindSpeed), 'km/h', Icons.air),
    ];
    return Column(
      children: [
        for (var row = 0; row < 2; row++) ...[
          if (row > 0) const SizedBox(height: AppSpacing.sm + 4),
          Row(
            children: [
              for (var col = 0; col < 2; col++) ...[
                if (col > 0) const SizedBox(width: AppSpacing.sm + 4),
                Expanded(
                  child: Reveal(
                    delay: Duration(milliseconds: 50 * (row * 2 + col)),
                    offset: 10,
                    child: _StatBox(stat: stats[row * 2 + col]),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _Stat {
  const _Stat(this.label, this.value, this.unit, this.icon);

  final String label;
  final String value;
  final String unit;
  final IconData icon;
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.stat});

  final _Stat stat;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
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
              Icon(stat.icon, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  stat.label,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(stat.value, style: textTheme.displayLarge),
              const SizedBox(width: 4),
              Text(
                stat.unit,
                style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
