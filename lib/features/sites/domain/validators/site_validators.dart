abstract final class SiteValidators {
  static const int maxNameLength = 60;

  static String? name(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter a site name.';
    if (text.length > maxNameLength) {
      return 'Site name must be $maxNameLength characters or fewer.';
    }
    return null;
  }

  static double? parseCoordinate(String? value) {
    final parsed = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
    if (parsed == null || !parsed.isFinite) return null;
    return parsed;
  }

  static bool isLatitude(double value) =>
      value.isFinite && value >= -90 && value <= 90;

  static bool isLongitude(double value) =>
      value.isFinite && value >= -180 && value <= 180;

  static String? latitude(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Enter a latitude.';
    final parsed = parseCoordinate(value);
    if (parsed == null) return 'Latitude must be a number.';
    if (!isLatitude(parsed)) return 'Latitude must be between -90 and 90.';
    return null;
  }

  static String? longitude(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Enter a longitude.';
    final parsed = parseCoordinate(value);
    if (parsed == null) return 'Longitude must be a number.';
    if (!isLongitude(parsed)) return 'Longitude must be between -180 and 180.';
    return null;
  }
}
