import '../../../../data/datasources/local/app_database.dart';
import '../models/actual_reading_model.dart';

abstract interface class ActualConditionLocalDataSource {
  Future<List<ActualReadingModel>> getActive(String userId, String planId);

  Future<void> upsertAll(List<ActualReadingModel> readings);
}

class ActualConditionLocalDataSourceImpl implements ActualConditionLocalDataSource {
  ActualConditionLocalDataSourceImpl(this._database);

  final AppDatabase _database;

  static const String _table = 'actual_conditions';

  @override
  Future<List<ActualReadingModel>> getActive(String userId, String planId) async {
    final db = await _database.instance;
    final rows = await db.query(
      _table,
      where: 'user_id = ? AND plan_id = ? AND is_deleted = 0',
      whereArgs: [userId, planId],
      orderBy: 'hour ASC',
    );
    return rows.map(ActualReadingModel.fromMap).toList();
  }

  @override
  Future<void> upsertAll(List<ActualReadingModel> readings) async {
    final db = await _database.instance;
    await db.transaction((txn) async {
      for (final reading in readings) {
        final updated = await txn.update(
          _table,
          reading.toMap(),
          where: 'id = ?',
          whereArgs: [reading.id],
        );
        if (updated == 0) {
          await txn.insert(_table, reading.toMap());
        }
      }
    });
  }
}
