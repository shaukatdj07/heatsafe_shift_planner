import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/number_text.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../forecast/domain/validators/weather_validators.dart';
import '../../domain/entities/condition_tolerance.dart';
import '../../domain/validators/actual_validators.dart';

Future<ConditionTolerance?> showToleranceDialog(
  BuildContext context,
  ConditionTolerance current,
) {
  return showDialog<ConditionTolerance>(
    context: context,
    builder: (_) => _ToleranceDialog(current: current),
  );
}

class _ToleranceDialog extends StatefulWidget {
  const _ToleranceDialog({required this.current});

  final ConditionTolerance current;

  @override
  State<_ToleranceDialog> createState() => _ToleranceDialogState();
}

class _ToleranceDialogState extends State<_ToleranceDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _temperature;
  late final TextEditingController _humidity;
  late final TextEditingController _wind;

  @override
  void initState() {
    super.initState();
    _temperature = TextEditingController(text: NumberText.compact(widget.current.temperature));
    _humidity = TextEditingController(text: NumberText.compact(widget.current.humidity));
    _wind = TextEditingController(text: NumberText.compact(widget.current.wind));
  }

  @override
  void dispose() {
    _temperature.dispose();
    _humidity.dispose();
    _wind.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      ConditionTolerance(
        temperature: WeatherValidators.parseNumber(_temperature.text)!,
        humidity: WeatherValidators.parseNumber(_humidity.text)!,
        wind: WeatherValidators.parseNumber(_wind.text)!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AlertDialog(
      title: const Text('Tolerance'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'A difference larger than these values is flagged. They are your own limits for this comparison.',
                style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _temperature,
                label: 'Temperature \u00B0C',
                prefixIcon: Icons.thermostat,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: ActualValidators.temperatureTolerance,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: _humidity,
                label: 'Humidity %',
                prefixIcon: Icons.water_drop_outlined,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: ActualValidators.humidityTolerance,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: _wind,
                label: 'Wind km/h',
                prefixIcon: Icons.air,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: ActualValidators.windTolerance,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save tolerance')),
      ],
    );
  }
}
