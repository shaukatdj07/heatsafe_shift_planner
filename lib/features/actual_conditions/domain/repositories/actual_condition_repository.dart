import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../entities/actual_input.dart';
import '../entities/actual_reading.dart';

abstract interface class ActualConditionRepository {
  Future<List<ActualReading>> getReadings({
    required String userId,
    required String planId,
  });

  Future<List<ActualReading>> saveReadings({
    required ShiftPlan plan,
    required List<ActualInput> inputs,
  });
}
