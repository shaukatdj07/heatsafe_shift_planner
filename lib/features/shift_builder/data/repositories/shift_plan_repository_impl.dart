import 'dart:async';
import 'dart:math' as math;

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/failures.dart';
import '../../../../domain/entities/sync_status.dart';
import '../../../sites/domain/entities/sync_report.dart';
import '../../domain/entities/plan_status.dart';
import '../../domain/entities/shift_plan.dart';
import '../../domain/repositories/shift_plan_repository.dart';
import '../../domain/validators/shift_validators.dart';
import '../datasources/shift_plan_local_data_source.dart';
import '../datasources/shift_plan_remote_data_source.dart';
import '../models/shift_plan_bundle.dart';
import '../models/shift_plan_model.dart';

class ShiftPlanRepositoryImpl implements ShiftPlanRepository {
  ShiftPlanRepositoryImpl({
    required ShiftPlanLocalDataSource local,
    required ShiftPlanRemoteDataSource remote,
    Uuid uuid = const Uuid(),
    DateTime Function()? clock,
    Duration remoteTimeout = const Duration(seconds: 15),
  })  : _local = local,
        _remote = remote,
        _uuid = uuid,
        _clock = clock ?? DateTime.now,
        _remoteTimeout = remoteTimeout;

  final ShiftPlanLocalDataSource _local;
  final ShiftPlanRemoteDataSource _remote;
  final Uuid _uuid;
  final DateTime Function() _clock;
  final Duration _remoteTimeout;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  @override
  void notifyChanged() => _changes.add(null);

  @override
  Future<List<ShiftPlan>> getPlans(String userId) {
    return _guardLocal(() async {
      final models = await _local.getActive(userId);
      return models.map((model) => model.toEntity()).toList();
    });
  }

  @override
  Future<ShiftPlan> createPlan({
    required String userId,
    required String siteId,
    required String name,
    required DateTime date,
    required int startMinutes,
    required int endMinutes,
    String? crewNote,
    DateTime? forecastFetchedAt,
  }) {
    return _guardLocal(() async {
      final cleanName = name.trim();
      final note = _cleanNote(crewNote);
      final day = _dateOnly(date);
      _validate(cleanName, note, startMinutes, endMinutes);
      await _ensureNameAvailable(userId, siteId, day, cleanName);
      final now = _clock().millisecondsSinceEpoch;
      final model = ShiftPlanModel(
        id: _uuid.v4(),
        userId: userId,
        siteId: siteId,
        name: cleanName,
        crewNote: note,
        planDate: day,
        startMinutes: startMinutes,
        endMinutes: endMinutes,
        status: PlanStatus.draft,
        forecastFetchedAt: forecastFetchedAt?.millisecondsSinceEpoch,
        createdAt: now,
        updatedAt: now,
        syncStatus: SyncStatus.pending,
        isDeleted: false,
      );
      await _local.upsert(model);
      _changes.add(null);
      return model.toEntity();
    });
  }

  @override
  Future<ShiftPlan> updatePlan(ShiftPlan plan) {
    return _guardLocal(() async {
      final existing = await _local.getById(plan.userId, plan.id);
      if (existing == null || existing.isDeleted) {
        throw const DatabaseFailure('This plan no longer exists.');
      }
      if (existing.status == PlanStatus.finalized) {
        throw const ValidationFailure(
          'This plan is final. Reopen it before making changes.',
        );
      }
      final cleanName = plan.name.trim();
      final note = _cleanNote(plan.crewNote);
      final day = _dateOnly(plan.date);
      _validate(cleanName, note, plan.startMinutes, plan.endMinutes);
      await _ensureNameAvailable(
        plan.userId,
        plan.siteId,
        day,
        cleanName,
        excludeId: plan.id,
      );
      final updated = existing.copyWith(
        name: cleanName,
        crewNote: note,
        clearCrewNote: note == null,
        planDate: day,
        startMinutes: plan.startMinutes,
        endMinutes: plan.endMinutes,
        forecastFetchedAt: plan.forecastFetchedAt?.millisecondsSinceEpoch,
        profileId: plan.profileId,
        updatedAt: _nextTimestamp(existing),
        syncStatus: SyncStatus.pending,
      );
      await _local.upsert(updated);
      _changes.add(null);
      return updated.toEntity();
    });
  }

  @override
  Future<void> deletePlan({required String userId, required String planId}) {
    return _guardLocal(() async {
      final existing = await _local.getById(userId, planId);
      if (existing == null || existing.isDeleted) return;
      await _local.softDelete(
        userId: userId,
        planId: planId,
        updatedAt: _nextTimestamp(existing),
      );
      _changes.add(null);
    });
  }

  @override
  Future<ShiftPlan> duplicatePlan({
    required ShiftPlan source,
    required DateTime date,
  }) {
    return _guardLocal(() async {
      final existing = await _local.getById(source.userId, source.id);
      if (existing == null || existing.isDeleted) {
        throw const DatabaseFailure('This plan no longer exists.');
      }
      final day = _dateOnly(date);
      final name = await _firstFreeName(
        existing.name,
        userId: existing.userId,
        siteId: existing.siteId,
        date: day,
        suffixFor: (attempt) => attempt == 1 ? ' (copy)' : ' (copy $attempt)',
      );
      final now = _clock().millisecondsSinceEpoch;
      final model = ShiftPlanModel(
        id: _uuid.v4(),
        userId: existing.userId,
        siteId: existing.siteId,
        profileId: existing.profileId,
        name: name,
        crewNote: existing.crewNote,
        planDate: day,
        startMinutes: existing.startMinutes,
        endMinutes: existing.endMinutes,
        status: PlanStatus.draft,
        createdAt: now,
        updatedAt: now,
        syncStatus: SyncStatus.pending,
        isDeleted: false,
      );
      await _local.duplicate(
        plan: model,
        sourcePlanId: existing.id,
        newId: () => _uuid.v4(),
        now: now,
      );
      _changes.add(null);
      return model.toEntity();
    });
  }

  @override
  Future<ShiftPlan> setStatus({
    required ShiftPlan plan,
    required PlanStatus status,
  }) {
    return _guardLocal(() async {
      final existing = await _local.getById(plan.userId, plan.id);
      if (existing == null || existing.isDeleted) {
        throw const DatabaseFailure('This plan no longer exists.');
      }
      if (existing.status == status) return existing.toEntity();
      if (status == PlanStatus.finalized &&
          !await _local.hasTimeBlocks(plan.userId, plan.id)) {
        throw const ValidationFailure(
          'Save a break plan before marking this plan as final.',
        );
      }
      final updated = existing.copyWith(
        status: status,
        updatedAt: _nextTimestamp(existing),
        syncStatus: SyncStatus.pending,
      );
      await _local.upsert(updated);
      _changes.add(null);
      return updated.toEntity();
    });
  }

  @override
  Future<bool> hasPlanAtSameTime({
    required String userId,
    required String siteId,
    required DateTime date,
    required int startMinutes,
    required int endMinutes,
    String? excludePlanId,
  }) {
    return _guardLocal(
      () => _local.sameTimeExists(
        userId: userId,
        siteId: siteId,
        date: _dateOnly(date),
        startMinutes: startMinutes,
        endMinutes: endMinutes,
        excludeId: excludePlanId,
      ),
    );
  }

  @override
  Future<SyncReport> sync(String userId) {
    return _guardLocal(() async {
      var pushed = 0;
      var pulled = 0;
      var conflicts = 0;
      var failed = 0;

      final unsynced = await _local.getUnsynced(userId);
      for (final item in unsynced) {
        final local = await _local.getBundle(userId, item.id);
        if (local == null) continue;
        try {
          final remote =
              await _remote.fetch(userId, item.id).timeout(_remoteTimeout);
          if (remote != null && remote.updatedAt > local.updatedAt) {
            await _applyRemote(userId, remote);
            conflicts++;
          } else {
            await _remote.upsert(local).timeout(_remoteTimeout);
            await _local.markSynced(userId, item.id, local.updatedAt);
            pushed++;
          }
        } on Object {
          await _local.markFailed(userId, item.id, local.updatedAt);
          failed++;
        }
      }

      List<ShiftPlanBundle>? remotePlans;
      try {
        remotePlans = await _remote.fetchAll(userId).timeout(_remoteTimeout);
      } on Object {
        failed++;
      }

      for (final remote in remotePlans ?? const <ShiftPlanBundle>[]) {
        if (remote.plan.userId != userId) continue;
        try {
          final local = await _local.getBundle(userId, remote.plan.id);
          if (local == null && remote.plan.isDeleted) continue;
          if (local != null && remote.updatedAt <= local.updatedAt) continue;
          await _applyRemote(userId, remote);
          pulled++;
        } on Object {
          failed++;
        }
      }

      if (pushed + pulled + conflicts > 0) _changes.add(null);

      return SyncReport(
        pushed: pushed,
        pulled: pulled,
        conflicts: conflicts,
        failed: failed,
      );
    });
  }

  Future<void> _applyRemote(String userId, ShiftPlanBundle remote) async {
    var plan = remote.plan;
    if (!await _local.siteExists(userId, plan.siteId)) {
      throw const SyncFailure('The site for this plan is not on this device yet.');
    }
    final profileId = plan.profileId;
    if (profileId != null && !await _local.profileExists(userId, profileId)) {
      plan = plan.copyWith(clearProfileId: true);
    }
    if (!plan.isDeleted) {
      final name = await _firstFreeName(
        plan.name,
        userId: userId,
        siteId: plan.siteId,
        date: plan.planDate,
        excludeId: plan.id,
        suffixFor: (attempt) => ' (${attempt + 1})',
      );
      if (name != plan.name) {
        plan = plan.copyWith(
          name: name,
          updatedAt: math.max(_clock().millisecondsSinceEpoch, remote.updatedAt + 1),
          syncStatus: SyncStatus.pending,
        );
      }
    }
    await _local.replaceFromBundle(remote.copyWith(plan: plan));
  }

  Future<String> _firstFreeName(
    String base, {
    required String userId,
    required String siteId,
    required DateTime date,
    required String Function(int attempt) suffixFor,
    String? excludeId,
  }) async {
    var candidate = base;
    var attempt = 0;
    while (await _local.nameExists(
      userId: userId,
      siteId: siteId,
      date: date,
      name: candidate,
      excludeId: excludeId,
    )) {
      attempt++;
      if (attempt > 200) {
        throw const ValidationFailure('A free plan name could not be found.');
      }
      final suffix = suffixFor(attempt);
      final room = ShiftValidators.maxNameLength - suffix.length;
      final trimmed =
          base.length > room ? base.substring(0, room).trimRight() : base;
      candidate = '$trimmed$suffix';
    }
    return candidate;
  }

  int _nextTimestamp(ShiftPlanModel existing) {
    return math.max(_clock().millisecondsSinceEpoch, existing.updatedAt + 1);
  }

  DateTime _dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

  String? _cleanNote(String? note) {
    final text = note?.trim() ?? '';
    return text.isEmpty ? null : text;
  }

  void _validate(String name, String? note, int startMinutes, int endMinutes) {
    final nameError = ShiftValidators.name(name);
    if (nameError != null) throw ValidationFailure(nameError);
    final noteError = ShiftValidators.crewNote(note);
    if (noteError != null) throw ValidationFailure(noteError);
    final rangeError = ShiftValidators.timeRange(startMinutes, endMinutes);
    if (rangeError != null) throw ValidationFailure(rangeError);
  }

  Future<void> _ensureNameAvailable(
    String userId,
    String siteId,
    DateTime date,
    String name, {
    String? excludeId,
  }) async {
    final exists = await _local.nameExists(
      userId: userId,
      siteId: siteId,
      date: date,
      name: name,
      excludeId: excludeId,
    );
    if (exists) {
      throw const ValidationFailure(
        'A plan with this name already exists for this site and date. Choose another name.',
      );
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
