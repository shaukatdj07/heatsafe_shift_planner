import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/services/injection.dart';
import '../../../../core/utils/number_text.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/notice_banner.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../domain/entities/alert_defaults.dart';
import '../../domain/entities/alert_profile.dart';
import '../../domain/entities/break_rules.dart';
import '../../domain/validators/alert_validators.dart';
import '../cubit/alert_settings_cubit.dart';
import '../cubit/alert_settings_state.dart';

class AlertSettingsPage extends StatelessWidget {
  const AlertSettingsPage({super.key});

  static Route<void> route(BuildContext context, String userId) {
    return MaterialPageRoute<void>(
      builder: (_) => BlocProvider<AlertSettingsCubit>(
        create: (_) => sl<AlertSettingsCubit>(param1: userId),
        child: const AlertSettingsPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alert settings')),
      body: SafeArea(
        child: BlocConsumer<AlertSettingsCubit, AlertSettingsState>(
          listenWhen: (previous, current) =>
              current.notice != null && previous.notice != current.notice,
          listener: (context, state) {
            final message = state.notice;
            if (message == null) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(message)),
            );
            context.read<AlertSettingsCubit>().consumeNotice();
          },
          builder: (context, state) {
            final profile = state.profile;
            if (state.status == AlertSettingsStatus.failed || profile == null) {
              if (state.status == AlertSettingsStatus.loading) {
                return const Center(child: CircularProgressIndicator());
              }
              return EmptyState(
                icon: Icons.error_outline,
                title: 'Alert settings could not be loaded',
                message: state.errorMessage ?? 'Try again.',
                action: FilledButton(
                  onPressed: () => context.read<AlertSettingsCubit>().load(),
                  child: const Text('Retry'),
                ),
              );
            }
            return _AlertForm(
              key: ValueKey(profile.updatedAt),
              profile: profile,
              isSaving: state.isSaving,
              saveError: state.saveError,
            );
          },
        ),
      ),
    );
  }
}

class _AlertForm extends StatefulWidget {
  const _AlertForm({
    required this.profile,
    required this.isSaving,
    required this.saveError,
    super.key,
  });

  final AlertProfile profile;
  final bool isSaving;
  final String? saveError;

  @override
  State<_AlertForm> createState() => _AlertFormState();
}

class _AlertFormState extends State<_AlertForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _policyName;
  late final TextEditingController _caution;
  late final TextEditingController _high;
  late final TextEditingController _humidity;
  late final TextEditingController _wind;
  late final TextEditingController _light;
  late final TextEditingController _moderate;
  late final TextEditingController _heavy;
  late final TextEditingController _cautionExtra;
  late final TextEditingController _highExtra;
  late final TextEditingController _hydration;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    final rules = profile.breakRules;
    _policyName = TextEditingController(text: profile.policyName);
    _caution = TextEditingController(text: NumberText.compact(profile.temperatureCaution));
    _high = TextEditingController(text: NumberText.compact(profile.temperatureHigh));
    _humidity = TextEditingController(text: NumberText.compact(profile.humidityCaution));
    _wind = TextEditingController(text: NumberText.compact(profile.windLimit));
    _light = TextEditingController(text: rules.lightMinutes.toString());
    _moderate = TextEditingController(text: rules.moderateMinutes.toString());
    _heavy = TextEditingController(text: rules.heavyMinutes.toString());
    _cautionExtra = TextEditingController(text: rules.cautionExtraMinutes.toString());
    _highExtra = TextEditingController(text: rules.highCautionExtraMinutes.toString());
    _hydration = TextEditingController(text: profile.hydrationPrompt);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AlertSettingsCubit>().clearSaveError();
    });
  }

  @override
  void dispose() {
    for (final controller in [
      _policyName,
      _caution,
      _high,
      _humidity,
      _wind,
      _light,
      _moderate,
      _heavy,
      _cautionExtra,
      _highExtra,
      _hydration,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  int get _largestBase {
    final values = [_light, _moderate, _heavy]
        .map((controller) => AlertValidators.parseMinutes(controller.text) ?? 0);
    return values.reduce((a, b) => a > b ? a : b);
  }

  void _revalidate() => _formKey.currentState?.validate();

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final updated = widget.profile.copyWith(
      policyName: _policyName.text,
      temperatureCaution: AlertValidators.parseNumber(_caution.text),
      temperatureHigh: AlertValidators.parseNumber(_high.text),
      humidityCaution: AlertValidators.parseNumber(_humidity.text),
      windLimit: AlertValidators.parseNumber(_wind.text),
      breakRules: BreakRules(
        lightMinutes: AlertValidators.parseMinutes(_light.text)!,
        moderateMinutes: AlertValidators.parseMinutes(_moderate.text)!,
        heavyMinutes: AlertValidators.parseMinutes(_heavy.text)!,
        cautionExtraMinutes: AlertValidators.parseMinutes(_cautionExtra.text)!,
        highCautionExtraMinutes: AlertValidators.parseMinutes(_highExtra.text)!,
      ),
      hydrationPrompt: _hydration.text,
    );
    await context.read<AlertSettingsCubit>().save(updated);
  }

  Future<void> _reset() async {
    final cubit = context.read<AlertSettingsCubit>();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Reset to example values?',
      message: 'Your thresholds, break rules and prompt will be replaced by the example values.',
      confirmLabel: 'Reset',
    );
    if (confirmed) await cubit.resetToDefaults();
  }

  @override
  Widget build(BuildContext context) {
    const decimalKeyboard = TextInputType.numberWithOptions(decimal: true, signed: true);
    const wholeKeyboard = TextInputType.number;
    final enabled = !widget.isSaving;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const NoticeBanner(
                  icon: Icons.info_outline,
                  message: AlertDefaults.disclaimer,
                ),
                const SizedBox(height: AppSpacing.md),
                if (widget.saveError != null) ...[
                  ErrorBanner(message: widget.saveError!),
                  const SizedBox(height: AppSpacing.md),
                ],
                AppTextField(
                  controller: _policyName,
                  label: 'Policy name',
                  prefixIcon: Icons.policy_outlined,
                  enabled: enabled,
                  textInputAction: TextInputAction.next,
                  validator: AlertValidators.policyName,
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(title: 'Thresholds'),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _caution,
                        label: 'Caution (\u00B0C)',
                        enabled: enabled,
                        keyboardType: decimalKeyboard,
                        textInputAction: TextInputAction.next,
                        validator: AlertValidators.temperature,
                        onChanged: (_) => _revalidate(),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppTextField(
                        controller: _high,
                        label: 'High caution (\u00B0C)',
                        enabled: enabled,
                        keyboardType: decimalKeyboard,
                        textInputAction: TextInputAction.next,
                        validator: (value) =>
                            AlertValidators.highTemperature(value, _caution.text),
                        onChanged: (_) => _revalidate(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _humidity,
                        label: 'Humidity caution (%)',
                        enabled: enabled,
                        keyboardType: decimalKeyboard,
                        textInputAction: TextInputAction.next,
                        validator: AlertValidators.humidity,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppTextField(
                        controller: _wind,
                        label: 'Wind limit (km/h)',
                        enabled: enabled,
                        keyboardType: decimalKeyboard,
                        textInputAction: TextInputAction.next,
                        validator: AlertValidators.windLimit,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(title: 'Rest per hour of work'),
                AppTextField(
                  controller: _light,
                  label: 'Light work (minutes)',
                  enabled: enabled,
                  keyboardType: wholeKeyboard,
                  textInputAction: TextInputAction.next,
                  validator: AlertValidators.baseRest,
                  onChanged: (_) => _revalidate(),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _moderate,
                  label: 'Moderate work (minutes)',
                  enabled: enabled,
                  keyboardType: wholeKeyboard,
                  textInputAction: TextInputAction.next,
                  validator: AlertValidators.baseRest,
                  onChanged: (_) => _revalidate(),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _heavy,
                  label: 'Heavy work (minutes)',
                  enabled: enabled,
                  keyboardType: wholeKeyboard,
                  textInputAction: TextInputAction.next,
                  validator: AlertValidators.baseRest,
                  onChanged: (_) => _revalidate(),
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(title: 'Extra rest in warm hours'),
                AppTextField(
                  controller: _cautionExtra,
                  label: 'Extra in caution hours (minutes)',
                  enabled: enabled,
                  keyboardType: wholeKeyboard,
                  textInputAction: TextInputAction.next,
                  validator: (value) => AlertValidators.extraRest(
                    value,
                    largestBaseMinutes: _largestBase,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _highExtra,
                  label: 'Extra in high caution hours (minutes)',
                  enabled: enabled,
                  keyboardType: wholeKeyboard,
                  textInputAction: TextInputAction.next,
                  validator: (value) => AlertValidators.extraRest(
                    value,
                    largestBaseMinutes: _largestBase,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(title: 'Hydration prompt'),
                AppTextField(
                  controller: _hydration,
                  label: 'Wording shown with breaks',
                  helperText: 'Up to ${AlertValidators.maxHydrationLength} characters.',
                  enabled: enabled,
                  maxLines: 3,
                  validator: AlertValidators.hydrationPrompt,
                ),
                const SizedBox(height: AppSpacing.xl),
                PrimaryButton(
                  label: 'Save settings',
                  isBusy: widget.isSaving,
                  onPressed: _save,
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: enabled ? _reset : null,
                  child: const Text('Reset to example values'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
