
import 'package:heatsafe_shift/domain/entities/sync_status.dart';
import 'package:heatsafe_shift/features/sites/data/datasources/site_local_data_source.dart';
import 'package:heatsafe_shift/features/sites/data/datasources/site_remote_data_source.dart';
import 'package:heatsafe_shift/features/sites/data/models/site_model.dart';

class FakeSiteLocalDataSource implements SiteLocalDataSource {
  final Map<String, SiteModel> rows = {};

  @override
  Future<List<SiteModel>> getActive(String userId) async {
    final list = rows.values
        .where((model) => model.userId == userId && !model.isDeleted)
        .toList();
    list.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return list;
  }

  @override
  Future<SiteModel?> getById(String userId, String id) async {
    final model = rows[id];
    return model != null && model.userId == userId ? model : null;
  }

  @override
  Future<bool> activeNameExists(
    String userId,
    String name, {
    String? excludeId,
  }) async {
    return rows.values.any(
      (model) =>
          model.userId == userId &&
          !model.isDeleted &&
          model.id != excludeId &&
          model.name.toLowerCase() == name.toLowerCase(),
    );
  }

  @override
  Future<void> upsert(SiteModel site) async {
    rows[site.id] = site;
  }

  @override
  Future<List<SiteModel>> getUnsynced(String userId) async {
    return rows.values
        .where(
          (model) =>
              model.userId == userId && model.syncStatus != SyncStatus.synced,
        )
        .toList();
  }

  @override
  Future<void> markSynced(String id, int updatedAt) async {
    final model = rows[id];
    if (model != null && model.updatedAt == updatedAt) {
      rows[id] = model.copyWith(syncStatus: SyncStatus.synced);
    }
  }

  @override
  Future<void> markFailed(String id, int updatedAt) async {
    final model = rows[id];
    if (model != null && model.updatedAt == updatedAt) {
      rows[id] = model.copyWith(syncStatus: SyncStatus.failed);
    }
  }
}

class FakeSiteRemoteDataSource implements SiteRemoteDataSource {
  final Map<String, SiteModel> docs = {};
  final List<SiteModel> strayDocs = [];
  bool failUpsert = false;
  bool failFetchAll = false;

  @override
  Future<SiteModel?> fetch(String userId, String id) async {
    final model = docs[id];
    return model != null && model.userId == userId ? model : null;
  }

  @override
  Future<List<SiteModel>> fetchAll(String userId) async {
    if (failFetchAll) throw StateError('offline');
    return [
      ...docs.values.where((model) => model.userId == userId),
      ...strayDocs,
    ];
  }

  @override
  Future<void> upsert(SiteModel site) async {
    if (failUpsert) throw StateError('offline');
    docs[site.id] = site;
  }
}
