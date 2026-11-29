import '../../../shift_builder/domain/shift_time.dart';

abstract final class TaskValidators {
  static const int maxNameLength = 60;
  static const int minDurationMinutes = 5;

  static String? name(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter a task name.';
    if (text.length > maxNameLength) {
      return 'Task name must be $maxNameLength characters or fewer.';
    }
    return null;
  }

  static int? parseDuration(String? value) => int.tryParse((value ?? '').trim());

  static String? duration(String? value, {required int shiftMinutes}) {
    if ((value ?? '').trim().isEmpty) return 'Enter a duration in minutes.';
    final parsed = parseDuration(value);
    if (parsed == null) return 'Use a whole number of minutes.';
    return durationMinutes(parsed, shiftMinutes: shiftMinutes);
  }

  static String? durationMinutes(int minutes, {required int shiftMinutes}) {
    if (minutes < minDurationMinutes) {
      return 'A task must be at least $minDurationMinutes minutes.';
    }
    if (minutes > shiftMinutes) {
      return 'A task cannot be longer than the shift (${ShiftTime.duration(shiftMinutes)}).';
    }
    return null;
  }

  static String? totalFit({
    required int otherTasksMinutes,
    required int durationMinutes,
    required int shiftMinutes,
  }) {
    final total = otherTasksMinutes + durationMinutes;
    if (total <= shiftMinutes) return null;
    return 'The tasks would total ${ShiftTime.duration(total)}, which is longer than the shift (${ShiftTime.duration(shiftMinutes)}). Shorten the tasks or extend the shift.';
  }

  static String? window({
    required int startMinutes,
    required int endMinutes,
    required int durationMinutes,
    required int shiftStartMinutes,
    required int shiftEndMinutes,
  }) {
    if (endMinutes <= startMinutes) {
      return 'The latest start must be after the earliest start.';
    }
    if (startMinutes < shiftStartMinutes || endMinutes > shiftEndMinutes) {
      return 'The window must stay within the shift (${ShiftTime.format(shiftStartMinutes)} to ${ShiftTime.format(shiftEndMinutes)}).';
    }
    if (endMinutes + durationMinutes > shiftEndMinutes) {
      return 'Starting at ${ShiftTime.format(endMinutes)} would finish after the shift ends. Choose an earlier window or a shorter task.';
    }
    return null;
  }
}
