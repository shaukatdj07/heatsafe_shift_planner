import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingCubit extends Cubit<bool> {
  OnboardingCubit(this._preferences) : super(_preferences.getBool(_key) ?? false);

  static const String _key = 'onboarding_completed';

  final SharedPreferences _preferences;

  Future<void> complete() async {
    await _preferences.setBool(_key, true);
    emit(true);
  }
}
