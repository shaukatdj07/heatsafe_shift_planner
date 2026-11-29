import '../../../../data/datasources/local/app_database.dart';
import '../models/alert_profile_model.dart';

abstract interface class AlertProfileLocalDataSource {
  Future<AlertProfileModel?> getActive(String userId);

  Future<AlertProfileModel?> getById(String userId, String id);

  Future<void> upsert(AlertProfileModel profile);

  Future<List<AlertProfileModel>> getUnsynced(String userId);

  Future<void> markSynced(String userId, String id, int updatedAt);

  Future<void> markFailed(String userId, String id, int updatedAt);
}

class AlertProfileLocalDataSourceImpl implements AlertProfileLocalDataSource {
  AlertProfileLocalDataSourceImpl(this._database);

  final AppDatabase _database;

  static const String _table = 'alert_profiles';

  @override
  Future<AlertProfileModel?> getActive(String userId) async {
    final db = await _database.instance;
    final rows = await db.query(
      _table,
      where: 'user_id = ? AND is_deleted = 0',
      whereArgs: [userId],
      orderBy: 'updated_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : AlertProfileModel.fromMap(rows.first);
  }

  @override
  Future<AlertProfileModel?> getById(String userId, String id) async {
    final db = await _database.instance;
    final rows = await db.query(
      _table,
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, id],
      limit: 1,
    );
    return rows.isEmpty ? null : AlertProfileModel.fromMap(rows.first);
  }

  @override
  Future<void> upsert(AlertProfileModel profile) async {
    final db = await _database.instance;
    await db.transaction((txn) async {
      final updated = await txn.update(
        _table,
        profile.toMap(),
        where: 'id = ?',
        whereArgs: [profile.id],
      );
      if (updated == 0) {
        await txn.insert(_table, profile.toMap());
      }
    });
  }

  @override
  Future<List<AlertProfileModel>> getUnsynced(String userId) async {
    final db = await _database.instance;
    final rows = await db.query(
      _table,
      where: "user_id = ? AND sync_status != 'synced'",
      whereArgs: [userId],
    );
    return rows.map(AlertProfileModel.fromMap).toList();
  }

  @override
  Future<void> markSynced(String userId, String id, int updatedAt) {
    return _mark(userId, id, updatedAt, 'synced');
  }

  @override
  Future<void> markFailed(String userId, String id, int updatedAt) {
    return _mark(userId, id, updatedAt, 'failed');
  }

  Future<void> _mark(String userId, String id, int updatedAt, String status) async {
    final db = await _database.instance;
    await db.update(
      _table,
      {'sync_status': status},
      where: 'user_id = ? AND id = ? AND updated_at <= ?',
      whereArgs: [userId, id, updatedAt],
    );
  }
}
