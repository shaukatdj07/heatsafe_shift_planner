import 'package:flutter/material.dart';

import '../../../../core/widgets/app_text_field.dart';
import '../../domain/validators/break_plan_validators.dart';

Future<int?> showEditBreakDialog(
  BuildContext context, {
  required int currentMinutes,
  required int suggestedMinutes,
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _EditBreakDialog(
      currentMinutes: currentMinutes,
      suggestedMinutes: suggestedMinutes,
    ),
  );
}

class _EditBreakDialog extends StatefulWidget {
  const _EditBreakDialog({
    required this.currentMinutes,
    required this.suggestedMinutes,
  });

  final int currentMinutes;
  final int suggestedMinutes;

  @override
  State<_EditBreakDialog> createState() => _EditBreakDialogState();
}

class _EditBreakDialogState extends State<_EditBreakDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _minutes;

  @override
  void initState() {
    super.initState();
    _minutes = TextEditingController(text: widget.currentMinutes.toString());
  }

  @override
  void dispose() {
    _minutes.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(int.parse(_minutes.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit break'),
      content: Form(
        key: _formKey,
        child: AppTextField(
          controller: _minutes,
          label: 'Break length (minutes)',
          prefixIcon: Icons.timer_outlined,
          helperText: 'Suggested by your rules: ${widget.suggestedMinutes} minutes.',
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          validator: BreakPlanValidators.breakMinutes,
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Apply')),
      ],
    );
  }
}
