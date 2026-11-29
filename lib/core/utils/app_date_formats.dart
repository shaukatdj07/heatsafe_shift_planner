import 'package:intl/intl.dart';

abstract final class AppDateFormats {
  static final DateFormat _fetchedAt = DateFormat('d MMM y, HH:mm');
  static final DateFormat _date = DateFormat('d MMM y');
  static final DateFormat _day = DateFormat('EEE d MMM');
  static final DateFormat _hour = DateFormat('HH:mm');

  static String fetchedAt(DateTime value) => _fetchedAt.format(value);

  static String date(DateTime value) => _date.format(value);

  static String day(DateTime value) => _day.format(value);

  static String hour(DateTime value) => _hour.format(value);
}
