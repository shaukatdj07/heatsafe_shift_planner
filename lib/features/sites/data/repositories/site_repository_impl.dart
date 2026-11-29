import 'dart:math' as math;

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/failures.dart';
import '../../../../domain/entities/sync_status.dart';
import '../../domain/entities/site.dart';
import '../../domain/entities/sync_report.dart';
import '../../domain/repositories/site_repository.dart';
import '../../domain/validators/site_validators.dart';
import '../datasources/site_local_data_source.dart';
import '../datasources/site_remote_data_source.dart';
import '../models/site_model.dart';

class SiteRepositoryImpl implements SiteRepository {
  SiteRepositoryImpl({
    required SiteLocalDataSource local,
    required SiteRemoteDataSource remote,
    Uuid uuid = const Uuid(),
    DateTime Function()? clock,
    Duration remoteTimeout = const Duration(seconds: 15),
  })  : _local = local,
        _remote = remote,
        _uuid = uuid,
        _clock = clock ?? DateTime.now,
        _remoteTimeout = remoteTimeout;

  final SiteLocalDataSource _local;
  final SiteRemoteDataSource _remote;
  final Uuid _uuid;
  final DateTime Function() _clock;
  final Duration _remoteTimeout;

  @override
  Future<List<Site>> getSites(String userId) {
    return _guardLocal(() async {
      final models = await _local.getActive(userId);
      return models.map((model) => model.toEntity()).toList();
    });
  }

  @override
  Future<Site> createSite({
    required String userId,
    required String name,
    required double latitude,
    required double longitude,
    String? timezone,
  }) {
    return _guardLocal(() async {
      final cleanName = name.trim();
      _validate(cleanName, latitude, longitude);
      await _ensureNameAvailable(userId, cleanName);
      final now = _clock().millisecondsSinceEpoch;
      final model = SiteModel(
        id: _uuid.v4(),
        userId: userId,
        name: cleanName,
        latitude: latitude,
        longitude: longitude,
        timezone: timezone,
        createdAt: now,
        updatedAt: now,
        syncStatus: SyncStatus.pending,
        isDeleted: false,
      );
      await _local.upsert(model);
      return model.toEntity();
    });
  }

  @override
  Future<Site> updateSite(Site site) {
    return _guardLocal(() async {
      final existing = await _local.getById(site.userId, site.id);
      if (existing == null || existing.isDeleted) {
        throw const DatabaseFailure('This site no longer exists.');
      }
      final cleanName = site.name.trim();
      _validate(cleanName, site.latitude, site.longitude);
      await _ensureNameAvailable(site.userId, cleanName, excludeId: site.id);
      final updated = existing.copyWith(
        name: cleanName,
        latitude: site.latitude,
        longitude: site.longitude,
        timezone: site.timezone,
        updatedAt: _nextTimestamp(existing),
        syncStatus: SyncStatus.pending,
      );
      await _local.upsert(updated);
      return updated.toEntity();
    });
  }

  @override
  Future<void> deleteSite({required String userId, required String siteId}) {
    return _guardLocal(() async {
      final existing = await _local.getById(userId, siteId);
      if (existing == null || existing.isDeleted) return;
      await _local.upsert(
        existing.copyWith(
          isDeleted: true,
          updatedAt: _nextTimestamp(existing),
          syncStatus: SyncStatus.pending,
        ),
      );
    });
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
        try {
          final remote =
              await _remote.fetch(userId, item.id).timeout(_remoteTimeout);
          if (remote != null && remote.updatedAt > item.updatedAt) {
            await _local.upsert(remote.copyWith(syncStatus: SyncStatus.synced));
            conflicts++;
          } else {
            await _remote.upsert(item).timeout(_remoteTimeout);
            await _local.markSynced(item.id, item.updatedAt);
            pushed++;
          }
        } on Object {
          await _local.markFailed(item.id, item.updatedAt);
          failed++;
        }
      }

      List<SiteModel>? remoteSites;
      try {
        remoteSites = await _remote.fetchAll(userId).timeout(_remoteTimeout);
      } on Object {
        failed++;
      }

      for (final remote in remoteSites ?? const <SiteModel>[]) {
        if (remote.userId != userId) continue;
        final local = await _local.getById(userId, remote.id);
        if (local == null || remote.updatedAt > local.updatedAt) {
          await _local.upsert(remote.copyWith(syncStatus: SyncStatus.synced));
          pulled++;
        }
      }

      return SyncReport(
        pushed: pushed,
        pulled: pulled,
        conflicts: conflicts,
        failed: failed,
      );
    });
  }

  int _nextTimestamp(SiteModel existing) {
    return math.max(_clock().millisecondsSinceEpoch, existing.updatedAt + 1);
  }

  void _validate(String name, double latitude, double longitude) {
    final nameError = SiteValidators.name(name);
    if (nameError != null) throw ValidationFailure(nameError);
    if (!SiteValidators.isLatitude(latitude)) {
      throw const ValidationFailure('Latitude must be between -90 and 90.');
    }
    if (!SiteValidators.isLongitude(longitude)) {
      throw const ValidationFailure('Longitude must be between -180 and 180.');
    }
  }

  Future<void> _ensureNameAvailable(
    String userId,
    String name, {
    String? excludeId,
  }) async {
    final exists = await _local.activeNameExists(
      userId,
      name,
      excludeId: excludeId,
    );
    if (exists) {
      throw const ValidationFailure('A site with this name already exists.');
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
