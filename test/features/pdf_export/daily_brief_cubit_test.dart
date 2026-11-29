import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:heatsafe_shift/features/alert_settings/domain/entities/alert_profile.dart';
import 'package:heatsafe_shift/features/alert_settings/domain/repositories/alert_profile_repository.dart';
import 'package:heatsafe_shift/features/break_plan/domain/entities/schedule_block.dart';
import 'package:heatsafe_shift/features/break_plan/domain/repositories/time_block_repository.dart';
import 'package:heatsafe_shift/features/forecast/domain/entities/forecast_snapshot.dart';
import 'package:heatsafe_shift/features/forecast/domain/entities/hourly_forecast.dart';
import 'package:heatsafe_shift/features/forecast/domain/entities/weather_source.dart';
import 'package:heatsafe_shift/features/forecast/domain/repositories/forecast_repository.dart';
import 'package:heatsafe_shift/features/pdf_export/domain/entities/daily_brief.dart';
import 'package:heatsafe_shift/features/pdf_export/domain/services/brief_output.dart';
import 'package:heatsafe_shift/features/pdf_export/domain/services/brief_pdf_generator.dart';
import 'package:heatsafe_shift/features/pdf_export/presentation/cubit/daily_brief_args.dart';
import 'package:heatsafe_shift/features/pdf_export/presentation/cubit/daily_brief_cubit.dart';
import 'package:heatsafe_shift/features/pdf_export/presentation/cubit/daily_brief_state.dart';
import 'package:heatsafe_shift/features/shift_builder/domain/entities/shift_plan.dart';
import 'package:heatsafe_shift/features/sites/domain/entities/site.dart';
import 'package:heatsafe_shift/features/sites/domain/entities/sync_report.dart';
import 'package:heatsafe_shift/features/task_planner/domain/entities/effort_level.dart';
import 'package:heatsafe_shift/features/task_planner/domain/entities/plan_task.dart';
import 'package:heatsafe_shift/features/task_planner/domain/entities/time_window.dart';
import 'package:heatsafe_shift/features/task_planner/domain/repositories/task_repository.dart';

import 'support.dart';

class _Tasks implements TaskRepository {
  _Tasks(this.tasks);

  final List<PlanTask> tasks;

  @override
  Future<List<PlanTask>> getTasks({required String userId, required String planId}) async =>
      tasks;

  @override
  Future<PlanTask> addTask({
    required ShiftPlan plan,
    required String name,
    required int durationMinutes,
    required EffortLevel effort,
    TimeWindow? window,
  }) => throw UnimplementedError();

  @override
  Future<PlanTask> updateTask({required ShiftPlan plan, required PlanTask task}) =>
      throw UnimplementedError();

  @override
  Future<void> deleteTask({required String userId, required String taskId}) =>
      throw UnimplementedError();

  @override
  Future<void> reorderTasks({
    required String userId,
    required String planId,
    required List<String> orderedIds,
  }) => throw UnimplementedError();
}

class _Blocks implements TimeBlockRepository {
  _Blocks(this.blocks);

  final List<ScheduleBlock> blocks;

  @override
  Future<List<ScheduleBlock>> getBlocks({
    required String userId,
    required String planId,
  }) async => blocks;

  @override
  Future<void> replaceBlocks({
    required ShiftPlan plan,
    required List<ScheduleBlock> blocks,
  }) => throw UnimplementedError();
}

class _Profiles implements AlertProfileRepository {
  @override
  Stream<void> get changes => const Stream.empty();

  @override
  Future<AlertProfile> getActiveProfile(String userId) async => briefProfile();

  @override
  Future<AlertProfile> saveProfile(AlertProfile profile) => throw UnimplementedError();

  @override
  Future<AlertProfile> resetToDefaults(String userId) => throw UnimplementedError();

  @override
  Future<SyncReport> sync(String userId) => throw UnimplementedError();
}

class _Forecasts implements ForecastRepository {
  _Forecasts(this.snapshot);

  final ForecastSnapshot? snapshot;

  @override
  Future<ForecastSnapshot?> getCached({
    required String userId,
    required String siteId,
    required WeatherSource source,
  }) async => source == WeatherSource.openMeteo ? snapshot : null;

  @override
  Future<ForecastSnapshot> refreshFromApi(Site site) => throw UnimplementedError();

  @override
  Future<ForecastSnapshot> saveManualHours({
    required Site site,
    required List<HourlyForecast> hours,
  }) => throw UnimplementedError();

  @override
  Future<void> clearManual(Site site) => throw UnimplementedError();
}

class _Generator implements BriefPdfGenerator {
  @override
  Future<Uint8List> generate(DailyBrief brief) async => Uint8List.fromList([1, 2, 3]);
}

class _Output implements BriefOutput {
  Completer<void>? gate;
  bool fail = false;
  int shares = 0;
  int prints = 0;

  @override
  Future<void> share({required Uint8List bytes, required String filename}) async {
    shares++;
    lastFilename = filename;
    await gate?.future;
    if (fail) throw Exception('share failed');
  }

  @override
  Future<void> printDocument({required Uint8List bytes, required String name}) async {
    prints++;
  }

  String? lastFilename;
}

Future<DailyBriefCubit> _cubit({
  required _Output output,
  bool withBlocks = true,
  bool withSnapshot = true,
}) async {
  final plan = briefPlan();
  final tasks = [
    briefTask('a', 120, EffortLevel.heavy, 0),
    briefTask('b', 90, EffortLevel.light, 1),
  ];
  final snapshot = briefSnapshot();
  final cubit = DailyBriefCubit(
    tasks: _Tasks(tasks),
    blocks: _Blocks(withBlocks ? briefBlocks(plan, tasks, snapshot) : const []),
    profiles: _Profiles(),
    forecasts: _Forecasts(withSnapshot ? snapshot : null),
    generator: _Generator(),
    output: output,
    args: DailyBriefArgs(plan: plan, siteName: 'Block C Site'),
    clock: () => DateTime(2026, 11, 10, 9),
  );
  await cubit.stream.firstWhere((state) => state.status != DailyBriefStatus.loading);
  return cubit;
}

void main() {
  test('loads a brief and the generated PDF bytes', () async {
    final cubit = await _cubit(output: _Output());
    expect(cubit.state.status, DailyBriefStatus.ready);
    expect(cubit.state.bytes, isNotNull);
    expect(cubit.state.brief!.siteName, 'Block C Site');
    await cubit.close();
  });

  test('fails with a clear message when no break plan is saved', () async {
    final cubit = await _cubit(output: _Output(), withBlocks: false);
    expect(cubit.state.status, DailyBriefStatus.failed);
    expect(cubit.state.errorMessage, contains('break plan'));
    await cubit.close();
  });

  test('fails when no forecast is available', () async {
    final cubit = await _cubit(output: _Output(), withSnapshot: false);
    expect(cubit.state.status, DailyBriefStatus.failed);
    expect(cubit.state.errorMessage, contains('weather source'));
    await cubit.close();
  });

  test('tapping share twice quickly shares only once', () async {
    final output = _Output()..gate = Completer<void>();
    final cubit = await _cubit(output: output);
    final first = cubit.share();
    final second = cubit.share();
    expect(cubit.state.isBusy, isTrue);
    output.gate!.complete();
    await Future.wait([first, second]);
    expect(output.shares, 1);
    expect(cubit.state.isBusy, isFalse);
    expect(output.lastFilename, 'shift-brief-block-c-site-2026-11-10.pdf');
    await cubit.close();
  });

  test('a failed share reports an error and keeps the brief', () async {
    final output = _Output()..fail = true;
    final cubit = await _cubit(output: output);
    await cubit.share();
    expect(cubit.state.actionError, isNotNull);
    expect(cubit.state.isBusy, isFalse);
    expect(cubit.state.status, DailyBriefStatus.ready);
    await cubit.close();
  });

  test('printing hands the PDF to the output once', () async {
    final output = _Output();
    final cubit = await _cubit(output: output);
    await cubit.printBrief();
    expect(output.prints, 1);
    await cubit.close();
  });
}
