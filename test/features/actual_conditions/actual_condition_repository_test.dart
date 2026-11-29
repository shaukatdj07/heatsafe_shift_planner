import 'package:flutter_test/flutter_test.dart';
import 'package:heatsafe_shift/core/errors/failures.dart';
import 'package:heatsafe_shift/domain/entities/sync_status.dart';
import 'package:heatsafe_shift/features/actual_conditions/data/datasources/actual_condition_local_data_source.dart';
import 'package:heatsafe_shift/features/actual_conditions/data/models/actual_reading_model.dart';
import 'package:heatsafe_shift/features/actual_conditions/data/repositories/actual_condition_repository_impl.dart';
import 'package:heatsafe_shift/features/actual_conditions/data/repositories/tolerance_repository_impl.dart';
import 'package:heatsafe_shift/features/actual_conditions/domain/entities/actual_input.dart';
import 'package:heatsafe_shift/features/actual_conditions/domain/entities/condition_tolerance.dart';
import 'package:heatsafe_shift/features/shift_builder/domain/entities/plan_status.dart';
import 'package:heatsafe_shift/features/shift_builder/domain/entities/shift_plan.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeLocal implements ActualConditionLocalDataSource {
  final Map<String, ActualReadingModel> rows = {};

  @override
  Future<List<ActualReadingModel>> getActive(String userId, String planId) async {
    final active = rows.values
        .where((row) => row.planId == planId && !row.isDeleted)
        .toList();
    active.sort((a, b) => a.hourMinutes.compareTo(b.hourMinutes));
    return active;
  }

  @override
  Future<void> upsertAll(List<ActualReadingModel> readings) async {
    for (final reading in readings) {
      rows[reading.id] = reading;
    }
  }
}

ShiftPlan _plan() {
  return ShiftPlan(
    id: 'plan',
    userId: 'user',
    siteId: 'site',
    name: 'Shift',
    date: DateTime(2026, 11, 10),
    startMinutes: 420,
    endMinutes: 600,
    status: PlanStatus.finalized,
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 1),
    syncStatus: SyncStatus.synced,
  );
}

void main() {
  late _FakeLocal local;
  late ActualConditionRepositoryImpl repository;
  var tick = 1000;

  setUp(() {
    local = _FakeLocal();
    tick = 1000;
    repository = ActualConditionRepositoryImpl(
      local: local,
      clock: () => DateTime.fromMillisecondsSinceEpoch(tick++),
    );
  });

  test('saves only hours that have values, as pending', () async {
    final saved = await repository.saveReadings(
      plan: _plan(),
      inputs: const [
        ActualInput(hourMinutes: 420, temperature: 31, humidity: 40),
        ActualInput(hourMinutes: 480),
      ],
    );
    expect(saved, hasLength(1));
    expect(saved.single.input.temperature, 31);
    expect(saved.single.syncStatus, SyncStatus.pending);
  });

  test('saving again updates the same row and advances its timestamp', () async {
    await repository.saveReadings(
      plan: _plan(),
      inputs: const [ActualInput(hourMinutes: 420, temperature: 31)],
    );
    final first = local.rows.values.single;
    await repository.saveReadings(
      plan: _plan(),
      inputs: const [ActualInput(hourMinutes: 420, temperature: 33)],
    );
    expect(local.rows, hasLength(1));
    expect(local.rows[first.id]!.temperature, 33);
    expect(local.rows[first.id]!.updatedAt, greaterThan(first.updatedAt));
  });

  test('an unchanged input does not rewrite the row', () async {
    await repository.saveReadings(
      plan: _plan(),
      inputs: const [ActualInput(hourMinutes: 420, temperature: 31)],
    );
    final before = local.rows.values.single.updatedAt;
    await repository.saveReadings(
      plan: _plan(),
      inputs: const [ActualInput(hourMinutes: 420, temperature: 31)],
    );
    expect(local.rows.values.single.updatedAt, before);
  });

  test('clearing an hour marks its row deleted and pending', () async {
    await repository.saveReadings(
      plan: _plan(),
      inputs: const [ActualInput(hourMinutes: 420, temperature: 31)],
    );
    final saved = await repository.saveReadings(
      plan: _plan(),
      inputs: const [ActualInput(hourMinutes: 420)],
    );
    expect(saved, isEmpty);
    expect(local.rows.values.single.isDeleted, isTrue);
    expect(local.rows.values.single.syncStatus, SyncStatus.pending);
  });

  test('rejects an hour outside the shift', () async {
    await expectLater(
      repository.saveReadings(
        plan: _plan(),
        inputs: const [ActualInput(hourMinutes: 720, temperature: 30)],
      ),
      throwsA(isA<ValidationFailure>()),
    );
    expect(local.rows, isEmpty);
  });

  test('rejects duplicate hours and invalid values without saving', () async {
    await expectLater(
      repository.saveReadings(
        plan: _plan(),
        inputs: const [
          ActualInput(hourMinutes: 420, temperature: 30),
          ActualInput(hourMinutes: 420, temperature: 31),
        ],
      ),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      repository.saveReadings(
        plan: _plan(),
        inputs: const [ActualInput(hourMinutes: 480, humidity: 150)],
      ),
      throwsA(isA<ValidationFailure>()),
    );
    expect(local.rows, isEmpty);
  });

  group('tolerance repository', () {
    test('returns defaults until saved, then the saved values per user', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final tolerances = ToleranceRepositoryImpl(preferences);
      expect(await tolerances.getTolerance('user'), ConditionTolerance.defaults);
      const custom = ConditionTolerance(temperature: 3, humidity: 15, wind: 7);
      await tolerances.saveTolerance('user', custom);
      expect(await tolerances.getTolerance('user'), custom);
      expect(await tolerances.getTolerance('other'), ConditionTolerance.defaults);
    });
  });
}
