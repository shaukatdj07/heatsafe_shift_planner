import '../entities/condition_tolerance.dart';

abstract interface class ToleranceRepository {
  Future<ConditionTolerance> getTolerance(String userId);

  Future<void> saveTolerance(String userId, ConditionTolerance tolerance);
}
