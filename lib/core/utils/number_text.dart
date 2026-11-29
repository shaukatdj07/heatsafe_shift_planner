abstract final class NumberText {
  static String compact(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }

  static String oneDecimal(double value) {
    return compact((value * 10).round() / 10);
  }

  static String signed(double value) {
    final rounded = (value * 10).round() / 10;
    if (rounded == 0) return '0';
    final text = compact(rounded.abs());
    return rounded > 0 ? '+$text' : '-$text';
  }
}
