import '../../../../data/datasources/local/app_database.dart';
import '../models/task_model.dart';

abstract interface class TaskLocalDataSource {
  Future<List<TaskModel>> getActive(String userId, String planId);

  Future<TaskModel?> getById(String userId, String id);

  Future<void> upsert(TaskModel task);

  Future<void> upsertAll(List<TaskModel> tasks);
}

class TaskLocalDataSourceImpl implements TaskLocalDataSource {
  TaskLocalDataSourceImpl(this._database);

  final AppDatabase _database;

  static const String _table = 'tasks';

  @override
  Future<List<TaskModel>> getActive(String userId, String planId) async {
    final db = await _database.instance;
    final rows = await db.query(
      _table,
      where: 'user_id = ? AND plan_id = ? AND is_deleted = 0',
      whereArgs: [userId, planId],
      orderBy: 'sort_order ASC, updated_at ASC',
    );
    return rows.map(TaskModel.fromMap).toList();
  }

  @override
  Future<TaskModel?> getById(String userId, String id) async {
    final db = await _database.instance;
    final rows = await db.query(
      _table,
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, id],
      limit: 1,
    );
    return rows.isEmpty ? null : TaskModel.fromMap(rows.first);
  }

  @override
  Future<void> upsert(TaskModel task) => upsertAll([task]);

  @override
  Future<void> upsertAll(List<TaskModel> tasks) async {
    final db = await _database.instance;
    await db.transaction((txn) async {
      for (final task in tasks) {
        final updated = await txn.update(
          _table,
          task.toMap(),
          where: 'id = ?',
          whereArgs: [task.id],
        );
        if (updated == 0) {
          await txn.insert(_table, task.toMap());
        }
      }
    });
  }
}
