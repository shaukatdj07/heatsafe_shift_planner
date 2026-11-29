import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/services/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_date_formats.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/picker_field.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../sites/domain/entities/site.dart';
import '../../domain/entities/manual_weather_block.dart';
import '../../domain/validators/weather_validators.dart';
import '../cubit/manual_weather_cubit.dart';
import '../cubit/manual_weather_state.dart';

class ManualWeatherPage extends StatefulWidget {
  const ManualWeatherPage({required this.site, super.key});

  final Site site;

  static Route<bool> route(BuildContext context, Site site) {
    return MaterialPageRoute<bool>(
      builder: (_) => BlocProvider<ManualWeatherCubit>(
        create: (_) => sl<ManualWeatherCubit>(param1: site),
        child: ManualWeatherPage(site: site),
      ),
    );
  }

  @override
  State<ManualWeatherPage> createState() => _ManualWeatherPageState();
}

class _ManualWeatherPageState extends State<ManualWeatherPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _start = TextEditingController();
  final TextEditingController _end = TextEditingController();
  final TextEditingController _temperature = TextEditingController();
  final TextEditingController _humidity = TextEditingController();
  final TextEditingController _wind = TextEditingController();
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _date = DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    _temperature.dispose();
    _humidity.dispose();
    _wind.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(today.year, today.month, today.day)
          .subtract(const Duration(days: 1)),
      lastDate: today.add(const Duration(days: 14)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _addBlock() {
    if (!_formKey.currentState!.validate()) return;
    final endHour = WeatherValidators.parseHour(_end.text)!;
    final block = ManualWeatherBlock(
      date: _date,
      startHour: WeatherValidators.parseHour(_start.text)!,
      endHour: endHour,
      temperature: WeatherValidators.parseNumber(_temperature.text)!,
      humidity: WeatherValidators.parseNumber(_humidity.text)!,
      windSpeed: WeatherValidators.parseNumber(_wind.text)!,
    );
    context.read<ManualWeatherCubit>().addBlock(block);
    _formKey.currentState!.reset();
    if (endHour < 24) _start.text = endHour.toString();
  }

  @override
  Widget build(BuildContext context) {
    const decimalKeyboard = TextInputType.numberWithOptions(decimal: true, signed: true);
    const wholeKeyboard = TextInputType.number;
    final isSaving =
        context.select((ManualWeatherCubit cubit) => cubit.state.isSaving);
    final errorMessage =
        context.select((ManualWeatherCubit cubit) => cubit.state.errorMessage);

    return BlocListener<ManualWeatherCubit, ManualWeatherState>(
      listenWhen: (previous, current) => !previous.saved && current.saved,
      listener: (context, state) => Navigator.of(context).pop(true),
      child: Scaffold(
        appBar: AppBar(title: const Text('Manual weather')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Enter values for a block of hours on one day. They are labelled Manual and used like forecast values.',
                      style: Theme.of(context)
                          .textTheme
                          .bodyLarge
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (errorMessage != null) ...[
                      ErrorBanner(message: errorMessage),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    PickerField(
                      label: 'Date',
                      value: AppDateFormats.date(_date),
                      icon: Icons.calendar_today_outlined,
                      onTap: isSaving ? null : _pickDate,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const SectionHeader(title: 'Conditions for the block'),
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: AppTextField(
                                  controller: _start,
                                  label: 'From hour',
prefixIcon: Icons.schedule,
                                  helperText: '0 to 23',
                                  enabled: !isSaving,
                                  keyboardType: wholeKeyboard,
                                  textInputAction: TextInputAction.next,
                                  validator: WeatherValidators.startHour,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: AppTextField(
                                  controller: _end,
                                  label: 'To hour',
prefixIcon: Icons.schedule,
                                  helperText: '1 to 24',
                                  enabled: !isSaving,
                                  keyboardType: wholeKeyboard,
                                  textInputAction: TextInputAction.next,
                                  validator: (value) =>
                                      WeatherValidators.endHour(value, _start.text),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            controller: _temperature,
                            label: 'Temperature (\u00B0C)',
prefixIcon: Icons.thermostat,
                            enabled: !isSaving,
                            keyboardType: decimalKeyboard,
                            textInputAction: TextInputAction.next,
                            validator: WeatherValidators.temperature,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            controller: _humidity,
                            label: 'Humidity (%)',
prefixIcon: Icons.water_drop_outlined,
                            enabled: !isSaving,
                            keyboardType: decimalKeyboard,
                            textInputAction: TextInputAction.next,
                            validator: WeatherValidators.humidity,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppTextField(
                            controller: _wind,
                            label: 'Wind speed (km/h)',
prefixIcon: Icons.air,
                            enabled: !isSaving,
                            keyboardType: decimalKeyboard,
                            textInputAction: TextInputAction.done,
                            validator: WeatherValidators.windSpeed,
                            onSubmitted: (_) => _addBlock(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: isSaving ? null : _addBlock,
                      icon: const Icon(Icons.add),
                      label: const Text('Add block'),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const _BlockList(),
                    PrimaryButton(
                      label: 'Save manual weather',
                      isBusy: isSaving,
                      onPressed: () => context.read<ManualWeatherCubit>().save(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BlockList extends StatelessWidget {
  const _BlockList();

  static String _hour(int hour) => '${hour.toString().padLeft(2, '0')}:00';

  @override
  Widget build(BuildContext context) {
    final blocks = context.select((ManualWeatherCubit cubit) => cubit.state.blocks);
    if (blocks.isEmpty) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Blocks to save'),
        for (var i = 0; i < blocks.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: AppCard(
              padding: const EdgeInsets.only(
                left: AppSpacing.md,
                top: AppSpacing.xs,
                bottom: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${AppDateFormats.day(blocks[i].date)}, ${_hour(blocks[i].startHour)} to ${_hour(blocks[i].endHour)}: '
                      '${blocks[i].temperature.toStringAsFixed(1)} \u00B0C, '
                      '${blocks[i].humidity.toStringAsFixed(0)} %, '
                      '${blocks[i].windSpeed.toStringAsFixed(1)} km/h',
                      style: textTheme.bodyMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove block ${i + 1}',
                    icon: const Icon(Icons.close),
                    onPressed: () =>
                        context.read<ManualWeatherCubit>().removeBlock(i),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}
