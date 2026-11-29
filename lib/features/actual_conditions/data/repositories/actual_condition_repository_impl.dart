import 'dart:math' as math;

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/failures.dart';
import '../../../../domain/entities/sync_status.dart';
import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../../../shift_builder/domain/shift_time.dart';
import '../../domain/engine/forecast_actual_engine.dart';
import '../../domain/entities/actual_input.dart';
import '../../domain/entities/actual_reading.dart';
import '../../domain/repositories/actual_condition_repository.dart';
import '../../domain/validators/actual_validators.dart';
import '../datasources/actual_condition_local_data_source.dart';
import '../models/actual_reading_model.dart';

class ActualConditionRepositoryImpl implements ActualConditionRepository {
  ActualConditionRepositoryImpl({
    required ActualConditionLocalDataSource local,
    Uuid uuid = const Uuid(),
    DateTime Function()? clock,
  })  : _local = local,
        _uuid = uuid,
        _clock = clock ?? DateTime.now;

  final ActualConditionLocalDataSource _local;
  final Uuid _uuid;
  final DateTime Function() _clock;

  @override
  Future<List<ActualReading>> getReadings({
    required String userId,
    required String planId,
  }) {
    return _guardLocal(() async {
      final models = await _local.getActive(userId, planId);
      return models.map((model) => model.toEntity()).toList();
    });
  }

  @override
  Future<List<ActualReading>> saveReadings({
    required ShiftPlan plan,
    required List<ActualInput> inputs,
  }) {
    return _guardLocal(() async {
      _validate(plan, inputs);
      final existing = {
        for (final model in await _local.getActive(plan.userId, plan.id))
          model.hourMinutes: model,
      };
      final now = _clock().millisecondsSinceEpoch;
      final writes = <ActualReadingModel>[];
      for (final input in inputs) {
        final current = existing[input.hourMinutes];
        if (current == null) {
          if (input.isEmpty) continue;
          writes.add(
            ActualReadingModel(
              id: _uuid.v4(),
              userId: plan.userId,
              planId: plan.id,
              hourMinutes: input.hourMinutes,
              temperature: input.temperature,
              humidity: input.humidity,
              wind: input.wind,
              updatedAt: now,
              syncStatus: SyncStatus.pending,
              isDeleted: false,
            ),
          );
          continue;
        }
        final stamp = math.max(now, current.updatedAt + 1);
        if (input.isEmpty) {
          writes.add(current.asDeleted(updatedAt: stamp));
        } else if (current.toInput() != input) {
          writes.add(current.withInput(input, updatedAt: stamp));
        }
      }
      if (writes.isNotEmpty) await _local.upsertAll(writes);
      final saved = await _local.getActive(plan.userId, plan.id);
      return saved.map((model) => model.toEntity()).toList();
    });
  }

  void _validate(ShiftPlan plan, List<ActualInput> inputs) {
    final hours = ForecastActualEngine.shiftHours(plan).toSet();
    final seen = <int>{};
    for (final input in inputs) {
      if (!hours.contains(input.hourMinutes)) {
        throw ValidationFailure(
          '${ShiftTime.format(input.hourMinutes)} is outside this shift.',
        );
      }
      if (!seen.add(input.hourMinutes)) {
        throw ValidationFailure(
          '${ShiftTime.format(input.hourMinutes)} appears more than once.',
        );
      }
      final error = ActualValidators.input(input);
      if (error != null) throw ValidationFailure(error);
    }
  }

  Future<T> _guardLocal<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DatabaseException {
      throw const DatabaseFailure();
    }
  }
}
