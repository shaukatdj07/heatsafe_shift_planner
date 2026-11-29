import 'dart:async';
import 'dart:math' as math;

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/failures.dart';
import '../../../../domain/entities/sync_status.dart';
import '../../../sites/domain/entities/sync_report.dart';
import '../../domain/entities/alert_defaults.dart';
import '../../domain/entities/alert_profile.dart';
import '../../domain/repositories/alert_profile_repository.dart';
import '../../domain/validators/alert_validators.dart';
import '../datasources/alert_profile_local_data_source.dart';
import '../datasources/alert_profile_remote_data_source.dart';
import '../models/alert_profile_model.dart';

class AlertProfileRepositoryImpl implements AlertProfileRepository {
  AlertProfileRepositoryImpl({
    required AlertProfileLocalDataSource local,
    required AlertProfileRemoteDataSource remote,
    Uuid uuid = const Uuid(),
    DateTime Function()? clock,
  })  : _local = local,
        _remote = remote,
        _uuid = uuid,
        _clock = clock ?? DateTime.now;

  final AlertProfileLocalDataSource _local;
  final AlertProfileRemoteDataSource _remote;
  static const Duration _remoteTimeout = Duration(seconds: 15);
  final Uuid _uuid;
  final DateTime Function() _clock;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<AlertProfile> getActiveProfile(String userId) {
    return _guardLocal(() async {
      final existing = await _local.getActive(userId);
      if (existing != null) return existing.toEntity();
      final created = _defaultModel(userId);
      await _local.upsert(created);
      return created.toEntity();
    });
  }

  @override
  Future<AlertProfile> saveProfile(AlertProfile profile) {
    return _guardLocal(() async {
      final existing = await _local.getById(profile.userId, profile.id);
      if (existing == null || existing.isDeleted) {
        throw const DatabaseFailure('These alert settings no longer exist.');
      }
      final candidate = profile.copyWith(
        policyName: profile.policyName.trim(),
        hydrationPrompt: profile.hydrationPrompt.trim(),
      );
      final error = AlertValidators.profile(candidate);
      if (error != null) throw ValidationFailure(error);
      final updated = existing.copyWith(
        policyName: candidate.policyName,
        temperatureCaution: candidate.temperatureCaution,
        temperatureHigh: candidate.temperatureHigh,
        humidityCaution: candidate.humidityCaution,
        windLimit: candidate.windLimit,
        breakRules: candidate.breakRules,
        hydrationPrompt: candidate.hydrationPrompt,
        updatedAt: _nextTimestamp(existing),
        syncStatus: SyncStatus.pending,
      );
      await _local.upsert(updated);
      _changes.add(null);
      return updated.toEntity();
    });
  }

  @override
  Future<AlertProfile> resetToDefaults(String userId) {
    return _guardLocal(() async {
      final existing = await _local.getActive(userId);
      if (existing == null) {
        final created = _defaultModel(userId);
        await _local.upsert(created);
        _changes.add(null);
        return created.toEntity();
      }
      final reset = existing.copyWith(
        policyName: AlertDefaults.policyName,
        temperatureCaution: AlertDefaults.temperatureCaution,
        temperatureHigh: AlertDefaults.temperatureHigh,
        humidityCaution: AlertDefaults.humidityCaution,
        windLimit: AlertDefaults.windLimit,
        breakRules: AlertDefaults.breakRules,
        hydrationPrompt: AlertDefaults.hydrationPrompt,
        updatedAt: _nextTimestamp(existing),
        syncStatus: SyncStatus.pending,
      );
      await _local.upsert(reset);
      _changes.add(null);
      return reset.toEntity();
    });
  }

  @override
  Future<SyncReport> sync(String userId) {
    return _guardLocal(() async {
      var pushed = 0;
      var pulled = 0;
      var conflicts = 0;
      var failed = 0;

      List<AlertProfileModel> remoteProfiles;
      try {
        remoteProfiles = await _remote.fetchAll(userId).timeout(_remoteTimeout);
      } on Object {
        final pending = await _local.getUnsynced(userId);
        for (final profile in pending) {
          await _local.markFailed(userId, profile.id, profile.updatedAt);
        }
        return SyncReport(failed: pending.isEmpty ? 1 : pending.length);
      }
      final remoteById = {for (final profile in remoteProfiles) profile.id: profile};
      final remoteHasActive = remoteProfiles.any((profile) => !profile.isDeleted);

      for (final profile in await _local.getUnsynced(userId)) {
        final remote = remoteById[profile.id];
        final isPristineDefault =
            remote == null && profile.updatedAt == profile.createdAt;
        if (isPristineDefault && remoteHasActive) {
          await _local.upsert(
            profile.copyWith(isDeleted: true, syncStatus: SyncStatus.synced),
          );
          continue;
        }
        try {
          if (remote != null && remote.updatedAt > profile.updatedAt) {
            await _local.upsert(remote);
            conflicts++;
          } else {
            await _remote.upsert(profile).timeout(_remoteTimeout);
            await _local.markSynced(userId, profile.id, profile.updatedAt);
            pushed++;
          }
        } on Object {
          await _local.markFailed(userId, profile.id, profile.updatedAt);
          failed++;
        }
      }

      for (final remote in remoteProfiles) {
        if (remote.userId != userId) continue;
        final local = await _local.getById(userId, remote.id);
        if (local == null && remote.isDeleted) continue;
        if (local != null && remote.updatedAt <= local.updatedAt) continue;
        try {
          await _local.upsert(remote);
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

  AlertProfileModel _defaultModel(String userId) {
    final now = _clock().millisecondsSinceEpoch;
    return AlertProfileModel(
      id: _uuid.v4(),
      userId: userId,
      policyName: AlertDefaults.policyName,
      temperatureCaution: AlertDefaults.temperatureCaution,
      temperatureHigh: AlertDefaults.temperatureHigh,
      humidityCaution: AlertDefaults.humidityCaution,
      windLimit: AlertDefaults.windLimit,
      breakRules: AlertDefaults.breakRules,
      hydrationPrompt: AlertDefaults.hydrationPrompt,
      createdAt: now,
      updatedAt: now,
      syncStatus: SyncStatus.pending,
      isDeleted: false,
    );
  }

  int _nextTimestamp(AlertProfileModel existing) {
    return math.max(_clock().millisecondsSinceEpoch, existing.updatedAt + 1);
  }

  Future<T> _guardLocal<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DatabaseException {
      throw const DatabaseFailure();
    }
  }
}
