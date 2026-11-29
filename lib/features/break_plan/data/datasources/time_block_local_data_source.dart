import '../../../../data/datasources/local/app_database.dart';
import '../models/time_block_model.dart';

abstract interface class TimeBlockLocalDataSource {
  Future<List<TimeBlockModel>> getForPlan(String userId, String planId);

  Future<void> replaceForPlan({
    required String userId,
    required String planId,
    required List<TimeBlockModel> blocks,
  });
}

class TimeBlockLocalDataSourceImpl implements TimeBlockLocalDataSource {
  TimeBlockLocalDataSourceImpl(this._database);

  final AppDatabase _database;

  static const String _table = 'time_blocks';

  @override
  Future<List<TimeBlockModel>> getForPlan(String userId, String planId) async {
    final db = await _database.instance;
    final rows = await db.query(
      _table,
      where: 'user_id = ? AND plan_id = ? AND is_deleted = 0',
      whereArgs: [userId, planId],
      orderBy: 'sort_order ASC',
    );
    return rows.map(TimeBlockModel.fromMap).toList();
  }

  @override
  Future<void> replaceForPlan({
    required String userId,
    required String planId,
    required List<TimeBlockModel> blocks,
  }) async {
    final db = await _database.instance;
    await db.transaction((txn) async {
      await txn.delete(
        _table,
        where: 'user_id = ? AND plan_id = ?',
        whereArgs: [userId, planId],
      );
      for (final block in blocks) {
        await txn.insert(_table, block.toMap());
      }
    });
  }
}
