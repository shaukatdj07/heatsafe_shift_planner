abstract final class BreakPlanValidators {
  static const int minBreakMinutes = 1;
  static const int maxBreakMinutes = 60;

  static String? breakMinutes(String? value) {
    final parsed = int.tryParse((value ?? '').trim());
    if (parsed == null) return 'Enter a whole number of minutes.';
    return breakMinutesValue(parsed);
  }

  static String? breakMinutesValue(int minutes) {
    if (minutes < minBreakMinutes || minutes > maxBreakMinutes) {
      return 'A break must be from $minBreakMinutes to $maxBreakMinutes minutes.';
    }
    return null;
  }
}
