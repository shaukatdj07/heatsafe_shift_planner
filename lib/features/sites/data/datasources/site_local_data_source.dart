import '../../../../data/datasources/local/app_database.dart';
import '../models/site_model.dart';

abstract interface class SiteLocalDataSource {
  Future<List<SiteModel>> getActive(String userId);

  Future<SiteModel?> getById(String userId, String id);

  Future<bool> activeNameExists(
    String userId,
    String name, {
    String? excludeId,
  });

  Future<void> upsert(SiteModel site);

  Future<List<SiteModel>> getUnsynced(String userId);

  Future<void> markSynced(String id, int updatedAt);

  Future<void> markFailed(String id, int updatedAt);
}

class SiteLocalDataSourceImpl implements SiteLocalDataSource {
  SiteLocalDataSourceImpl(this._database);

  final AppDatabase _database;

  static const String _table = 'sites';

  @override
  Future<List<SiteModel>> getActive(String userId) async {
    final db = await _database.instance;
    final rows = await db.query(
      _table,
      where: 'user_id = ? AND is_deleted = 0',
      whereArgs: [userId],
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(SiteModel.fromMap).toList();
  }

  @override
  Future<SiteModel?> getById(String userId, String id) async {
    final db = await _database.instance;
    final rows = await db.query(
      _table,
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, id],
      limit: 1,
    );
    return rows.isEmpty ? null : SiteModel.fromMap(rows.first);
  }

  @override
  Future<bool> activeNameExists(
    String userId,
    String name, {
    String? excludeId,
  }) async {
    final db = await _database.instance;
    final exclusion = excludeId == null ? '' : ' AND id != ?';
    final rows = await db.query(
      _table,
      columns: ['id'],
      where: 'user_id = ? AND is_deleted = 0 AND LOWER(name) = LOWER(?)$exclusion',
      whereArgs: [userId, name, if (excludeId != null) excludeId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  @override
  Future<void> upsert(SiteModel site) async {
    final db = await _database.instance;
    await db.transaction((txn) async {
      final updated = await txn.update(
        _table,
        site.toMap(),
        where: 'id = ?',
        whereArgs: [site.id],
      );
      if (updated == 0) {
        await txn.insert(_table, site.toMap());
      }
    });
  }

  @override
  Future<List<SiteModel>> getUnsynced(String userId) async {
    final db = await _database.instance;
    final rows = await db.query(
      _table,
      where: "user_id = ? AND sync_status != 'synced'",
      whereArgs: [userId],
    );
    return rows.map(SiteModel.fromMap).toList();
  }

  @override
  Future<void> markSynced(String id, int updatedAt) async {
    final db = await _database.instance;
    await db.update(
      _table,
      {'sync_status': 'synced'},
      where: 'id = ? AND updated_at = ?',
      whereArgs: [id, updatedAt],
    );
  }

  @override
  Future<void> markFailed(String id, int updatedAt) async {
    final db = await _database.instance;
    await db.update(
      _table,
      {'sync_status': 'failed'},
      where: 'id = ? AND updated_at = ?',
      whereArgs: [id, updatedAt],
    );
  }
}
