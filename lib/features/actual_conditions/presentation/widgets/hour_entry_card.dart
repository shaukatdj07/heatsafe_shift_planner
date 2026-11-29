import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/number_text.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../shift_builder/domain/shift_time.dart';
import '../../domain/entities/hour_comparison.dart';
import '../../domain/validators/actual_validators.dart';
import '../cubit/hour_draft.dart';

class HourEntryCard extends StatefulWidget {
  const HourEntryCard({
    required this.initial,
    required this.comparison,
    required this.onChanged,
    super.key,
  });

  final HourDraft initial;
  final HourComparison comparison;
  final void Function(ActualField field, String value) onChanged;

  @override
  State<HourEntryCard> createState() => _HourEntryCardState();
}

class _HourEntryCardState extends State<HourEntryCard> {
  late final TextEditingController _temperature;
  late final TextEditingController _humidity;
  late final TextEditingController _wind;

  @override
  void initState() {
    super.initState();
    _temperature = TextEditingController(text: widget.initial.temperature);
    _humidity = TextEditingController(text: widget.initial.humidity);
    _wind = TextEditingController(text: widget.initial.wind);
  }

  @override
  void dispose() {
    _temperature.dispose();
    _humidity.dispose();
    _wind.dispose();
    super.dispose();
  }

  String _forecastText(double? value, String unit) =>
      value == null ? 'no data' : '${NumberText.oneDecimal(value)} $unit';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final comparison = widget.comparison;
    final start = comparison.hourMinutes;
    final fields = [
      AppTextField(
        controller: _temperature,
        label: 'Temp \u00B0C',
        prefixIcon: Icons.thermostat,
        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
        validator: ActualValidators.temperatureField,
        onChanged: (value) => widget.onChanged(ActualField.temperature, value),
      ),
      AppTextField(
        controller: _humidity,
        label: 'Humidity %',
        prefixIcon: Icons.water_drop_outlined,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: ActualValidators.humidityField,
        onChanged: (value) => widget.onChanged(ActualField.humidity, value),
      ),
      AppTextField(
        controller: _wind,
        label: 'Wind km/h',
        prefixIcon: Icons.air,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: ActualValidators.windField,
        onChanged: (value) => widget.onChanged(ActualField.wind, value),
      ),
    ];

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm + 4),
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
              if (comparison.exceedsTolerance) const _ToleranceBadge(),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            comparison.hasForecast
                ? 'Forecast: ${_forecastText(comparison.temperature.forecast, '\u00B0C')}, ${_forecastText(comparison.humidity.forecast, '%')}, ${_forecastText(comparison.wind.forecast, 'km/h')}'
                : 'No forecast for this hour.',
            style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 420) {
                return Column(
                  children: [
                    for (var i = 0; i < fields.length; i++) ...[
                      if (i > 0) const SizedBox(height: AppSpacing.sm),
                      fields[i],
                    ],
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < fields.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.sm),
                    Expanded(child: fields[i]),
                  ],
                ],
              );
            },
          ),
          _Differences(comparison: comparison),
        ],
      ),
    );
  }
}

class _ToleranceBadge extends StatelessWidget {
  const _ToleranceBadge();

  @override
  Widget build(BuildContext context) {
    return const StatusPill(
      label: 'Above tolerance',
      tone: PillTone.caution,
      icon: Icons.warning_amber_outlined,
    );
  }
}

class _Differences extends StatelessWidget {
  const _Differences({required this.comparison});

  final HourComparison comparison;

  @override
  Widget build(BuildContext context) {
    final entries = [
      ('Temperature', comparison.temperature, '\u00B0C'),
      ('Humidity', comparison.humidity, '%'),
      ('Wind', comparison.wind, 'km/h'),
    ].where((entry) => entry.$2.difference != null).toList();
    if (entries.isEmpty) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Actual minus forecast', style: textTheme.bodySmall),
          for (final entry in entries)
            Row(
              children: [
                if (entry.$2.exceedsTolerance) ...[
                  const Icon(Icons.warning_amber_outlined, size: 16, color: AppColors.caution),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Expanded(
                  child: Text(
                    '${entry.$1}: ${NumberText.signed(entry.$2.difference!)} ${entry.$3}${entry.$2.exceedsTolerance ? ', above tolerance' : ''}',
                    style: textTheme.bodyLarge?.copyWith(
                      fontWeight:
                          entry.$2.exceedsTolerance ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
