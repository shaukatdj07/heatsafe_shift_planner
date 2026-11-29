import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/plan_steps.dart';
import '../../../../core/services/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_date_formats.dart';
import '../../../../core/utils/time_picking.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/page_header.dart';
import '../../../../core/widgets/picker_field.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/notice_banner.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/step_indicator.dart';
import '../../../task_planner/presentation/pages/task_planner_page.dart';
import '../../domain/entities/shift_plan.dart';
import '../../domain/shift_time.dart';
import '../../domain/validators/shift_validators.dart';
import '../cubit/shift_builder_args.dart';
import '../cubit/shift_builder_cubit.dart';
import '../cubit/shift_builder_state.dart';
import '../widgets/time_field_button.dart';

class ShiftBuilderPage extends StatefulWidget {
  const ShiftBuilderPage({required this.args, super.key});

  final ShiftBuilderArgs args;

  static Route<ShiftPlan> route(BuildContext context, ShiftBuilderArgs args) {
    return MaterialPageRoute<ShiftPlan>(
      builder: (_) => BlocProvider<ShiftBuilderCubit>(
        create: (_) => sl<ShiftBuilderCubit>(param1: args),
        child: ShiftBuilderPage(args: args),
      ),
    );
  }

  @override
  State<ShiftBuilderPage> createState() => _ShiftBuilderPageState();
}

class _ShiftBuilderPageState extends State<ShiftBuilderPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _note;

  bool get _isEditing => widget.args.plan != null;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.args.plan?.name ?? 'Shift plan');
    _note = TextEditingController(text: widget.args.plan?.crewNote ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate(ShiftBuilderCubit cubit, DateTime current) async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 2, 12, 31),
    );
    if (picked != null) cubit.setDate(picked);
  }

  Future<void> _pickStart(ShiftBuilderCubit cubit, int current) async {
    final minutes = await pickTimeMinutes(context, current);
    if (minutes != null) cubit.setStart(minutes);
  }

  Future<void> _pickEnd(ShiftBuilderCubit cubit, int current) async {
    final minutes = await pickTimeMinutes(context, current);
    if (minutes != null) cubit.setEnd(minutes);
  }

  Future<void> _submit({bool openTasks = false}) async {
    if (!_formKey.currentState!.validate()) return;
    final cubit = context.read<ShiftBuilderCubit>();
    var result = await cubit.save(name: _name.text, crewNote: _note.text);
    if (!mounted) return;
    if (result == ShiftSaveResult.needsConfirmation) {
      final confirmed = await showConfirmDialog(
        context,
        title: 'Save another plan?',
        message:
            'A plan for this site, date and time already exists. Save this one as well?',
        confirmLabel: 'Save anyway',
      );
      if (!confirmed || !mounted) return;
      result = await cubit.save(
        name: _name.text,
        crewNote: _note.text,
        confirmDuplicate: true,
      );
    }
    if (result != ShiftSaveResult.saved || !mounted) return;
    final saved = cubit.state.savedPlan;
    if (openTasks && saved != null) {
      await Navigator.of(context).push(
        TaskPlannerPage.route(
          context,
          saved,
          siteName: widget.args.site.name,
          preferredSource: widget.args.preferredSource,
        ),
      );
      if (mounted) await cubit.refreshTasks();
      return;
    }
    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ShiftBuilderCubit>();
    final site = widget.args.site;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit shift' : 'Shift builder')),
      body: SafeArea(
        child: BlocBuilder<ShiftBuilderCubit, ShiftBuilderState>(
          builder: (context, state) {
            final timeError = state.timeError;
            final canSave = timeError == null && state.tasksError == null;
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
                        const StepIndicator(
                          steps: PlanSteps.labels,
                          currentIndex: 0,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        PageHeader(
                          title: site.name,
                          lines: [
                            '${site.latitude.toStringAsFixed(4)}, ${site.longitude.toStringAsFixed(4)}',
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (state.errorMessage != null) ...[
                          ErrorBanner(message: state.errorMessage!),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (state.tasksError != null) ...[
                          NoticeBanner(
                            icon: Icons.warning_amber_outlined,
                            message: state.tasksError!,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (state.coverageMessage != null) ...[
                          NoticeBanner(
                            icon: Icons.warning_amber_outlined,
                            message: state.coverageMessage!,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        const SectionHeader(title: 'Shift details'),
                        AppTextField(
                          controller: _name,
                          label: 'Plan name',
                         // prefixIcon: Icons.badge_outlined,
                          enabled: !state.isSaving,
                          textInputAction: TextInputAction.next,
                          validator: ShiftValidators.name,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        PickerField(
                          label: 'Date',
                          value: AppDateFormats.date(state.date),
                          icon: Icons.calendar_today_outlined,
                          onTap: state.isSaving
                              ? null
                              : () => _pickDate(cubit, state.date),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TimeFieldButton(
                                label: 'Start',
                                value: ShiftTime.format(state.startMinutes),
                                onPressed: state.isSaving
                                    ? null
                                    : () => _pickStart(cubit, state.startMinutes),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: TimeFieldButton(
                                label: 'End',
                                value: ShiftTime.format(state.endMinutes),
                                onPressed: state.isSaving
                                    ? null
                                    : () => _pickEnd(cubit, state.endMinutes),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (timeError != null)
                          Text(
                            timeError,
                            style: textTheme.bodyMedium
                                ?.copyWith(color: AppColors.error),
                          )
                        else
                          Text(
                            'Duration: ${ShiftTime.duration(state.durationMinutes)}',
                            style: textTheme.bodyMedium
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          controller: _note,
                          label: 'Crew name or notes',
                          //prefixIcon: Icons.groups_outlined,
                          helperText: 'Optional, up to ${ShiftValidators.maxNoteLength} characters.',
                          enabled: !state.isSaving,
                          maxLines: 3,
                          validator: ShiftValidators.crewNote,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppCard(
                          child: Row(
                            children: [
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  state.taskCount == 0
                                      ? 'Tasks: none added yet'
                                      : 'Tasks: ${state.taskCount}, ${ShiftTime.duration(state.taskMinutes)} planned',
                                  style: textTheme.titleMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        PrimaryButton(
                          label: 'Save and plan tasks',
                          icon: Icons.arrow_forward,
                          isBusy: state.isSaving,
                          onPressed: canSave ? () => _submit(openTasks: true) : null,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        OutlinedButton(
                          onPressed: canSave && !state.isSaving ? _submit : null,
                          child: const Text('Save draft'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
