import 'package:equatable/equatable.dart';

import '../../../shift_builder/domain/shift_time.dart';

class TimeWindow extends Equatable {
  const TimeWindow({required this.startMinutes, required this.endMinutes});

  final int startMinutes;
  final int endMinutes;

  String get label =>
      '${ShiftTime.format(startMinutes)} and ${ShiftTime.format(endMinutes)}';

  String encode() =>
      '${ShiftTime.format(startMinutes)}-${ShiftTime.format(endMinutes)}';

  static TimeWindow? decode(String? value) {
    if (value == null) return null;
    final parts = value.split('-');
    if (parts.length != 2) return null;
    final start = ShiftTime.parse(parts[0]);
    final end = ShiftTime.parse(parts[1]);
    if (start == null || end == null) return null;
    return TimeWindow(startMinutes: start, endMinutes: end);
  }

  @override
  List<Object?> get props => [startMinutes, endMinutes];
}
