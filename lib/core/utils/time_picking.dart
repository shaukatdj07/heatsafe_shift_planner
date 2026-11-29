import 'package:flutter/material.dart';

Future<int?> pickTimeMinutes(BuildContext context, int currentMinutes) async {
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(
      hour: (currentMinutes ~/ 60).clamp(0, 23),
      minute: currentMinutes % 60,
    ),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
  );
  if (picked == null) return null;
  return picked.hour * 60 + picked.minute;
}
