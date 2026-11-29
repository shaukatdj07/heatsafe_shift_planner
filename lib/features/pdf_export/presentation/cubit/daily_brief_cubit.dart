import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../alert_settings/domain/repositories/alert_profile_repository.dart';
import '../../../break_plan/domain/repositories/time_block_repository.dart';
import '../../../forecast/domain/entities/forecast_snapshot.dart';
import '../../../forecast/domain/entities/weather_source.dart';
import '../../../forecast/domain/repositories/forecast_repository.dart';
import '../../../shift_builder/domain/shift_time.dart';
import '../../../task_planner/domain/repositories/task_repository.dart';
import '../../domain/daily_brief_builder.dart';
import '../../domain/entities/daily_brief.dart';
import '../../domain/services/brief_output.dart';
import '../../domain/services/brief_pdf_generator.dart';
import 'daily_brief_args.dart';
import 'daily_brief_state.dart';

class DailyBriefCubit extends Cubit<DailyBriefState> {
  DailyBriefCubit({
    required TaskRepository tasks,
    required TimeBlockRepository blocks,
    required AlertProfileRepository profiles,
    required ForecastRepository forecasts,
    required BriefPdfGenerator generator,
    required BriefOutput output,
    required DailyBriefArgs args,
    DateTime Function()? clock,
  })  : _tasks = tasks,
        _blocks = blocks,
        _profiles = profiles,
        _forecasts = forecasts,
        _generator = generator,
        _output = output,
        _args = args,
        _clock = clock ?? DateTime.now,
        super(const DailyBriefState()) {
    unawaited(load());
  }

  final TaskRepository _tasks;
  final TimeBlockRepository _blocks;
  final AlertProfileRepository _profiles;
  final ForecastRepository _forecasts;
  final BriefPdfGenerator _generator;
  final BriefOutput _output;
  final DailyBriefArgs _args;
  final DateTime Function() _clock;

  Future<void> load() async {
    emit(const DailyBriefState());
    final plan = _args.plan;
    try {
      final tasks = await _tasks.getTasks(userId: plan.userId, planId: plan.id);
      final blocks = await _blocks.getBlocks(userId: plan.userId, planId: plan.id);
      final profile = await _profiles.getActiveProfile(plan.userId);
      final snapshot = await _snapshotFor();
      final brief = DailyBriefBuilder.build(
        plan: plan,
        siteName: _args.siteName,
        tasks: tasks,
        blocks: blocks,
        profile: profile,
        snapshot: snapshot,
        now: _clock(),
      );
      final bytes = await _generator.generate(brief);
      if (isClosed) return;
      emit(
        DailyBriefState(
          status: DailyBriefStatus.ready,
          brief: brief,
          bytes: bytes,
        ),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(
        DailyBriefState(
          status: DailyBriefStatus.failed,
          errorMessage: failure.message,
        ),
      );
    } on Object {
      if (isClosed) return;
      emit(
        const DailyBriefState(
          status: DailyBriefStatus.failed,
          errorMessage:
              'The PDF could not be created. Your plan data is unchanged. Try again.',
        ),
      );
    }
  }

  Future<void> share() {
    return _runOutput(
      (bytes, brief) => _output.share(bytes: bytes, filename: _filename(brief.siteName)),
    );
  }

  Future<void> printBrief() {
    return _runOutput(
      (bytes, brief) =>
          _output.printDocument(bytes: bytes, name: _filename(brief.siteName)),
    );
  }

  void clearActionError() => emit(state.copyWith(clearActionError: true));

  Future<void> _runOutput(
    Future<void> Function(Uint8List bytes, DailyBrief brief) action,
  ) async {
    final bytes = state.bytes;
    final brief = state.brief;
    if (state.isBusy || bytes == null || brief == null) return;
    emit(state.copyWith(isBusy: true, clearActionError: true));
    try {
      await action(bytes, brief);
      if (isClosed) return;
      emit(state.copyWith(isBusy: false));
    } on Object {
      if (isClosed) return;
      emit(
        state.copyWith(
          isBusy: false,
          actionError: 'The PDF could not be shared or printed. Try again.',
        ),
      );
    }
  }

  Future<ForecastSnapshot?> _snapshotFor() async {
    final plan = _args.plan;
    final openMeteo = await _cached(WeatherSource.openMeteo);
    final manual = await _cached(WeatherSource.manual);
    final fetchedAt = plan.forecastFetchedAt?.millisecondsSinceEpoch;
    if (fetchedAt != null) {
      for (final snapshot in [openMeteo, manual]) {
        if (snapshot != null &&
            snapshot.fetchedAt.millisecondsSinceEpoch == fetchedAt) {
          return snapshot;
        }
      }
    }
    return openMeteo ?? manual;
  }

  Future<ForecastSnapshot?> _cached(WeatherSource source) async {
    final plan = _args.plan;
    try {
      return await _forecasts.getCached(
        userId: plan.userId,
        siteId: plan.siteId,
        source: source,
      );
    } on Failure {
      return null;
    }
  }

  String _filename(String siteName) {
    final plan = _args.plan;
    final slug = siteName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final site = slug.isEmpty ? 'site' : slug;
    return 'shift-brief-$site-${ShiftTime.dateKey(plan.date)}.pdf';
  }
}
