import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/time_picking.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../../../shift_builder/domain/shift_time.dart';
import '../../../shift_builder/presentation/widgets/time_field_button.dart';
import '../../domain/entities/effort_level.dart';
import '../../domain/entities/plan_task.dart';
import '../../domain/entities/time_window.dart';
import '../../domain/validators/task_validators.dart';
import '../cubit/task_planner_cubit.dart';

class TaskFormPage extends StatefulWidget {
  const TaskFormPage({required this.plan, this.task, super.key});

  final ShiftPlan plan;
  final PlanTask? task;

  static Route<void> route(
    BuildContext context, {
    required ShiftPlan plan,
    PlanTask? task,
  }) {
    final cubit = context.read<TaskPlannerCubit>();
    return MaterialPageRoute<void>(
      builder: (_) => BlocProvider<TaskPlannerCubit>.value(
        value: cubit,
        child: TaskFormPage(plan: plan, task: task),
      ),
    );
  }

  @override
  State<TaskFormPage> createState() => _TaskFormPageState();
}

class _TaskFormPageState extends State<TaskFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _duration;
  late EffortLevel _effort;
  late bool _useWindow;
  late int _windowStart;
  late int _windowEnd;

  bool get _isEditing => widget.task != null;

  int get _otherTasksMinutes {
    final tasks = context.read<TaskPlannerCubit>().state.tasks;
    return tasks
        .where((item) => item.id != widget.task?.id)
        .fold(0, (total, item) => total + item.durationMinutes);
  }

  int get _remainingMinutes => widget.plan.durationMinutes - _otherTasksMinutes;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _name = TextEditingController(text: task?.name ?? '');
    _duration = TextEditingController(text: task?.durationMinutes.toString() ?? '');
    _duration.addListener(_onDurationChanged);
    _effort = task?.effort ?? EffortLevel.moderate;
    _useWindow = task?.window != null;
    _windowStart = task?.window?.startMinutes ?? widget.plan.startMinutes;
    _windowEnd = task?.window?.endMinutes ?? widget.plan.endMinutes;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TaskPlannerCubit>().clearSaveError();
    });
  }

  void _onDurationChanged() {
    if (_useWindow && mounted) setState(() {});
  }

  @override
  void dispose() {
    _name.dispose();
    _duration.dispose();
    super.dispose();
  }

  String? get _windowError {
    if (!_useWindow) return null;
    final duration = TaskValidators.parseDuration(_duration.text) ??
        TaskValidators.minDurationMinutes;
    return TaskValidators.window(
      startMinutes: _windowStart,
      endMinutes: _windowEnd,
      durationMinutes: duration,
      shiftStartMinutes: widget.plan.startMinutes,
      shiftEndMinutes: widget.plan.endMinutes,
    );
  }

  Future<void> _pickWindowStart() async {
    final minutes = await pickTimeMinutes(context, _windowStart);
    if (minutes != null) setState(() => _windowStart = minutes);
  }

  Future<void> _pickWindowEnd() async {
    final minutes = await pickTimeMinutes(context, _windowEnd);
    if (minutes != null) setState(() => _windowEnd = minutes);
  }

  void _toggleWindow(bool value) {
    setState(() {
      _useWindow = value;
      if (value && !_isEditing) {
        final duration = TaskValidators.parseDuration(_duration.text) ?? 30;
        _windowStart = widget.plan.startMinutes;
        _windowEnd = (widget.plan.endMinutes - duration)
            .clamp(widget.plan.startMinutes + 5, widget.plan.endMinutes);
      }
    });
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState!.validate();
    if (!valid || _windowError != null) {
      setState(() {});
      return;
    }
    final duration = TaskValidators.parseDuration(_duration.text)!;
    final window = _useWindow
        ? TimeWindow(startMinutes: _windowStart, endMinutes: _windowEnd)
        : null;
    final cubit = context.read<TaskPlannerCubit>();
    final task = widget.task;
    final saved = task == null
        ? await cubit.addTask(
            name: _name.text,
            durationMinutes: duration,
            effort: _effort,
            window: window,
          )
        : await cubit.updateTask(
            task.copyWith(
              name: _name.text,
              durationMinutes: duration,
              effort: _effort,
              window: window,
              clearWindow: window == null,
            ),
          );
    if (saved && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = context.select((TaskPlannerCubit cubit) => cubit.state.isSaving);
    final saveError =
        context.select((TaskPlannerCubit cubit) => cubit.state.saveError);
    final textTheme = Theme.of(context).textTheme;
    final windowError = _windowError;

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit task' : 'Add task')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (saveError != null) ...[
                      ErrorBanner(message: saveError),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    AppTextField(
                      controller: _name,
                      label: 'Task name',
                      enabled: !isSaving,
                      textInputAction: TextInputAction.next,
                      validator: TaskValidators.name,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      controller: _duration,
                      label: 'Duration (minutes)',
                      prefixIcon: Icons.timer_outlined,
                      helperText:
                          'At least ${TaskValidators.minDurationMinutes} minutes. Time left in the shift: ${ShiftTime.duration(_remainingMinutes)}.',
                      enabled: !isSaving,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      validator: (value) => TaskValidators.duration(
                        value,
                        shiftMinutes: widget.plan.durationMinutes,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const SizedBox(height: AppSpacing.md),
                    const SectionHeader(title: 'Effort level'),
                    SegmentedButton<EffortLevel>(
                      segments: [
                        for (final level in EffortLevel.values)
                          ButtonSegment(value: level, label: Text(level.label)),
                      ],
                      selected: {_effort},
                      onSelectionChanged: isSaving
                          ? null
                          : (selection) => setState(() => _effort = selection.first),
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor: AppColors.primarySoft,
                        selectedForegroundColor: AppColors.primary,
                        shape: const RoundedRectangleBorder(borderRadius: AppRadius.medium),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Preferred start window'),
                      subtitle: const Text(
                        'Choose when this task should ideally start.',
                      ),
                      value: _useWindow,
                      onChanged: isSaving ? null : _toggleWindow,
                    ),
                    if (_useWindow) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TimeFieldButton(
                              label: 'Earliest',
                              value: ShiftTime.format(_windowStart),
                              onPressed: isSaving ? null : _pickWindowStart,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: TimeFieldButton(
                              label: 'Latest',
                              value: ShiftTime.format(_windowEnd),
                              onPressed: isSaving ? null : _pickWindowEnd,
                            ),
                          ),
                        ],
                      ),
                      if (windowError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.sm),
                          child: Text(
                            windowError,
                            style: textTheme.bodyMedium
                                ?.copyWith(color: AppColors.error),
                          ),
                        ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    PrimaryButton(
                      label: 'Save task',
                      isBusy: isSaving,
                      onPressed: _submit,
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
