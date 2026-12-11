import 'package:shared_preferences/shared_preferences.dart';

/// Small wrapper around SharedPreferences for profile extras and settings.
class SettingsPreferences {
  static const _kPhone = 'profile_phone';
  static const _kJobTitle = 'profile_job_title';
  static const _kCompany = 'profile_company';
  static const _kUseCelsius = 'pref_use_celsius';
  static const _kNotifications = 'pref_notifications';

  static Future<({String phone, String jobTitle, String company})>
      loadProfile() async {
    final p = await SharedPreferences.getInstance();
    return (
      phone: p.getString(_kPhone) ?? '',
      jobTitle: p.getString(_kJobTitle) ?? '',
      company: p.getString(_kCompany) ?? '',
    );
  }

  static Future<void> saveProfile({
    required String phone,
    required String jobTitle,
    required String company,
  }) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kPhone, phone);
    await p.setString(_kJobTitle, jobTitle);
    await p.setString(_kCompany, company);
  }

  static Future<bool> useCelsius() async =>
      (await SharedPreferences.getInstance()).getBool(_kUseCelsius) ?? true;

  static Future<void> setUseCelsius(bool value) async =>
      (await SharedPreferences.getInstance()).setBool(_kUseCelsius, value);

  static Future<bool> notificationsEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_kNotifications) ?? true;

  static Future<void> setNotificationsEnabled(bool value) async =>
      (await SharedPreferences.getInstance()).setBool(_kNotifications, value);

  static Future<void> clearAll() async =>
      (await SharedPreferences.getInstance()).clear();
}
