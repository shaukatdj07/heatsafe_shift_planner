import 'package:flutter/material.dart';

import '../../../../core/widgets/picker_field.dart';

class TimeFieldButton extends StatelessWidget {
  const TimeFieldButton({
    required this.label,
    required this.value,
    required this.onPressed,
    super.key,
  });

  final String label;
  final String value;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return PickerField(
      label: label,
      value: value,
      icon: Icons.schedule,
      onTap: onPressed,
    );
  }
}
