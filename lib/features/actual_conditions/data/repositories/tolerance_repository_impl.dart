import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/condition_tolerance.dart';
import '../../domain/repositories/tolerance_repository.dart';

class ToleranceRepositoryImpl implements ToleranceRepository {
  ToleranceRepositoryImpl(this._preferences);

  final SharedPreferences _preferences;

  String _key(String userId, String name) => 'tolerance.$userId.$name';

  @override
  Future<ConditionTolerance> getTolerance(String userId) async {
    const defaults = ConditionTolerance.defaults;
    return ConditionTolerance(
      temperature:
          _preferences.getDouble(_key(userId, 'temperature')) ?? defaults.temperature,
      humidity: _preferences.getDouble(_key(userId, 'humidity')) ?? defaults.humidity,
      wind: _preferences.getDouble(_key(userId, 'wind')) ?? defaults.wind,
    );
  }

  @override
  Future<void> saveTolerance(String userId, ConditionTolerance tolerance) async {
    await _preferences.setDouble(_key(userId, 'temperature'), tolerance.temperature);
    await _preferences.setDouble(_key(userId, 'humidity'), tolerance.humidity);
    await _preferences.setDouble(_key(userId, 'wind'), tolerance.wind);
  }
}
