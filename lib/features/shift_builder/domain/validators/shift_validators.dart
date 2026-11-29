import '../shift_time.dart';

abstract final class ShiftValidators {
  static const int maxNameLength = 60;
  static const int maxNoteLength = 200;
  static const int minShiftMinutes = 30;

  static String? name(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter a plan name.';
    if (text.length > maxNameLength) {
      return 'Plan name must be $maxNameLength characters or fewer.';
    }
    return null;
  }

  static String? crewNote(String? value) {
    if ((value?.trim().length ?? 0) > maxNoteLength) {
      return 'Notes must be $maxNoteLength characters or fewer.';
    }
    return null;
  }

  static String? timeRange(int startMinutes, int endMinutes) {
    if (startMinutes < 0 || endMinutes > ShiftTime.minutesPerDay) {
      return 'Shift times must stay within one day.';
    }
    if (endMinutes <= startMinutes) {
      return 'End time must be after the start time. Shifts cannot cross midnight, so split them into two shifts.';
    }
    if (endMinutes - startMinutes < minShiftMinutes) {
      return 'A shift must be at least $minShiftMinutes minutes long.';
    }
    return null;
  }
}
