import 'dart:math' as math;

import 'package:sqflite/sqflite.dart';

import '../../../../data/datasources/local/app_database.dart';
import '../../../../domain/entities/sync_status.dart';
import '../../domain/shift_time.dart';
import '../models/shift_plan_bundle.dart';
import '../models/shift_plan_model.dart';

abstract interface class ShiftPlanLocalDataSource {
  Future<List<ShiftPlanModel>> getActive(String userId);

  Future<ShiftPlanModel?> getById(String userId, String id);

  Future<bool> nameExists({
    required String userId,
    required String siteId,
    required DateTime date,
    required String name,
    String? excludeId,
  });

  Future<bool> sameTimeExists({
    required String userId,
    required String siteId,
    required DateTime date,
    required int startMinutes,
    required int endMinutes,
    String? excludeId,
  });

  Future<void> upsert(ShiftPlanModel plan);

  Future<void> softDelete({
    required String userId,
    required String planId,
    required int updatedAt,
  });

  Future<bool> hasTimeBlocks(String userId, String planId);

  Future<void> duplicate({
    required ShiftPlanModel plan,
    required String sourcePlanId,
    required String Function() newId,
    required int now,
  });

  Future<List<ShiftPlanModel>> getUnsynced(String userId);

  Future<ShiftPlanBundle?> getBundle(String userId, String planId);

  Future<void> replaceFromBundle(ShiftPlanBundle bundle);

  Future<void> markSynced(String userId, String planId, int updatedAt);

  Future<void> markFailed(String userId, String planId, int updatedAt);

  Future<bool> siteExists(String userId, String siteId);

  Future<bool> profileExists(String userId, String profileId);
}

class _ChildTable {
  const _ChildTable(this.name, this.columns, this.orderBy);

  final String name;
  final List<String> columns;
  final String orderBy;
}

class ShiftPlanLocalDataSourceImpl implements ShiftPlanLocalDataSource {
  ShiftPlanLocalDataSourceImpl(this._database);

  final AppDatabase _database;

  static const String _table = 'shift_plans';

  static const _ChildTable _tasks = _ChildTable(
    'tasks',
    [
      'id',
      'name',
      'duration_minutes',
      'effort_level',
      'planned_start',
      'sort_order',
      'updated_at',
    ],
    'sort_order ASC',
  );

  static const _ChildTable _blocks = _ChildTable(
    'time_blocks',
    [
      'id',
      'block_type',
      'start_time',
      'end_time',
      'task_id',
      'task_name',
      'effort_level',
      'risk_level',
      'flag_reason',
      'hydration_prompt',
      'suggested_minutes',
      'is_edited',
      'sort_order',
      'updated_at',
    ],
    'sort_order ASC',
  );

  static const _ChildTable _actuals = _ChildTable(
    'actual_conditions',
    [
      'id',
      'hour',
      'temperature',
      'humidity',
      'wind',
      'notes',
      'updated_at',
    ],
    'hour ASC',
  );

  static const List<_ChildTable> _children = [_tasks, _blocks, _actuals];

  @override
  Future<List<ShiftPlanModel>> getActive(String userId) async {
    final db = await _database.instance;
    final rows = await db.query(
      _table,
      where: 'user_id = ? AND is_deleted = 0',
      whereArgs: [userId],
      orderBy: 'plan_date DESC, start_time DESC, name COLLATE NOCASE ASC',
    );
    final pending = await _pendingChildStatuses(db, userId);
    return rows
        .map(ShiftPlanModel.fromMap)
        .map((model) => _withChildStatus(model, pending))
        .toList();
  }

  @override
  Future<ShiftPlanModel?> getById(String userId, String id) async {
    final db = await _database.instance;
    final rows = await db.query(
      _table,
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, id],
      limit: 1,
    );
    return rows.isEmpty ? null : ShiftPlanModel.fromMap(rows.first);
  }

  @override
  Future<bool> nameExists({
    required String userId,
    required String siteId,
    required DateTime date,
    required String name,
    String? excludeId,
  }) async {
    final db = await _database.instance;
    final exclusion = excludeId == null ? '' : ' AND id != ?';
    final rows = await db.query(
      _table,
      columns: ['id'],
      where:
          'user_id = ? AND site_id = ? AND plan_date = ? AND is_deleted = 0 AND LOWER(name) = LOWER(?)$exclusion',
      whereArgs: [
        userId,
        siteId,
        ShiftTime.dateKey(date),
        name,
        if (excludeId != null) excludeId,
      ],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  @override
  Future<bool> sameTimeExists({
    required String userId,
    required String siteId,
    required DateTime date,
    required int startMinutes,
    required int endMinutes,
    String? excludeId,
  }) async {
    final db = await _database.instance;
    final exclusion = excludeId == null ? '' : ' AND id != ?';
    final rows = await db.query(
      _table,
      columns: ['id'],
      where:
          'user_id = ? AND site_id = ? AND plan_date = ? AND start_time = ? AND end_time = ? AND is_deleted = 0$exclusion',
      whereArgs: [
        userId,
        siteId,
        ShiftTime.dateKey(date),
        ShiftTime.format(startMinutes),
        ShiftTime.format(endMinutes),
        if (excludeId != null) excludeId,
      ],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  @override
  Future<void> upsert(ShiftPlanModel plan) async {
    final db = await _database.instance;
    await db.transaction((txn) async {
      final updated = await txn.update(
        _table,
        plan.toMap(),
        where: 'id = ?',
        whereArgs: [plan.id],
      );
      if (updated == 0) {
        await txn.insert(_table, plan.toMap());
      }
    });
  }

  @override
  Future<void> softDelete({
    required String userId,
    required String planId,
    required int updatedAt,
  }) async {
    final db = await _database.instance;
    await db.transaction((txn) async {
      await txn.update(
        _table,
        {'is_deleted': 1, 'updated_at': updatedAt, 'sync_status': 'pending'},
        where: 'user_id = ? AND id = ?',
        whereArgs: [userId, planId],
      );
      for (final table in _children) {
        await txn.rawUpdate(
          "UPDATE ${table.name} SET is_deleted = 1, sync_status = 'pending', updated_at = MAX(updated_at + 1, ?) WHERE user_id = ? AND plan_id = ? AND is_deleted = 0",
          [updatedAt, userId, planId],
        );
      }
    });
  }

  @override
  Future<bool> hasTimeBlocks(String userId, String planId) async {
    final db = await _database.instance;
    final rows = await db.query(
      _blocks.name,
      columns: ['id'],
      where: 'user_id = ? AND plan_id = ? AND is_deleted = 0',
      whereArgs: [userId, planId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  @override
  Future<void> duplicate({
    required ShiftPlanModel plan,
    required String sourcePlanId,
    required String Function() newId,
    required int now,
  }) async {
    final db = await _database.instance;
    await db.transaction((txn) async {
      await txn.insert(_table, plan.toMap());
      final taskIds = <String, String>{};
      final tasks = await txn.query(
        _tasks.name,
        where: 'user_id = ? AND plan_id = ? AND is_deleted = 0',
        whereArgs: [plan.userId, sourcePlanId],
        orderBy: _tasks.orderBy,
      );
      for (final row in tasks) {
        final id = newId();
        taskIds[row['id']! as String] = id;
        await txn.insert(_tasks.name, {
          ...row,
          'id': id,
          'plan_id': plan.id,
          'updated_at': now,
          'sync_status': 'pending',
        });
      }
      final blocks = await txn.query(
        _blocks.name,
        where: 'user_id = ? AND plan_id = ? AND is_deleted = 0',
        whereArgs: [plan.userId, sourcePlanId],
        orderBy: _blocks.orderBy,
      );
      for (final row in blocks) {
        final taskId = row['task_id'] as String?;
        await txn.insert(_blocks.name, {
          ...row,
          'id': newId(),
          'plan_id': plan.id,
          'task_id': taskId == null ? null : taskIds[taskId],
          'updated_at': now,
          'sync_status': 'pending',
        });
      }
    });
  }

  @override
  Future<List<ShiftPlanModel>> getUnsynced(String userId) async {
    final db = await _database.instance;
    final rows = await db.query(
      _table,
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    final pending = await _pendingChildStatuses(db, userId);
    return rows
        .map(ShiftPlanModel.fromMap)
        .map((model) => _withChildStatus(model, pending))
        .where((model) => model.syncStatus != SyncStatus.synced)
        .toList();
  }

  @override
  Future<ShiftPlanBundle?> getBundle(String userId, String planId) async {
    final db = await _database.instance;
    final rows = await db.query(
      _table,
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, planId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final plan = ShiftPlanModel.fromMap(rows.first);
    final tasks = await _readChildren(db, _tasks, userId, planId);
    final blocks = await _readChildren(db, _blocks, userId, planId);
    final actuals = await _readChildren(db, _actuals, userId, planId);
    final updatedAt = [
      plan.updatedAt,
      tasks.updatedAt,
      blocks.updatedAt,
      actuals.updatedAt,
    ].reduce(math.max);
    return ShiftPlanBundle(
      plan: plan,
      updatedAt: updatedAt,
      tasks: tasks.rows,
      blocks: blocks.rows,
      actuals: actuals.rows,
    );
  }

  @override
  Future<void> replaceFromBundle(ShiftPlanBundle bundle) async {
    final db = await _database.instance;
    final plan = bundle.plan;
    await db.transaction((txn) async {
      final updated = await txn.update(
        _table,
        plan.toMap(),
        where: 'id = ?',
        whereArgs: [plan.id],
      );
      if (updated == 0) {
        await txn.insert(_table, plan.toMap());
      }
      for (final table in _children) {
        await txn.delete(
          table.name,
          where: 'user_id = ? AND plan_id = ?',
          whereArgs: [plan.userId, plan.id],
        );
      }
      await _insertRows(txn, _tasks, bundle.tasks, plan);
      await _insertRows(txn, _blocks, bundle.blocks, plan);
      await _insertRows(txn, _actuals, bundle.actuals, plan);
    });
  }

  @override
  Future<void> markSynced(String userId, String planId, int updatedAt) {
    return _mark(userId, planId, updatedAt, SyncStatus.synced);
  }

  @override
  Future<void> markFailed(String userId, String planId, int updatedAt) {
    return _mark(userId, planId, updatedAt, SyncStatus.failed);
  }

  @override
  Future<bool> siteExists(String userId, String siteId) async {
    final db = await _database.instance;
    final rows = await db.query(
      'sites',
      columns: ['id'],
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, siteId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  @override
  Future<bool> profileExists(String userId, String profileId) async {
    final db = await _database.instance;
    final rows = await db.query(
      'alert_profiles',
      columns: ['id'],
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, profileId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> _mark(
    String userId,
    String planId,
    int updatedAt,
    SyncStatus status,
  ) async {
    final db = await _database.instance;
    await db.transaction((txn) async {
      await txn.update(
        _table,
        {'sync_status': status.name},
        where: 'user_id = ? AND id = ? AND updated_at <= ?',
        whereArgs: [userId, planId, updatedAt],
      );
      for (final table in _children) {
        await txn.update(
          table.name,
          {'sync_status': status.name},
          where:
              "user_id = ? AND plan_id = ? AND updated_at <= ? AND sync_status != 'synced'",
          whereArgs: [userId, planId, updatedAt],
        );
      }
    });
  }

  Future<({int updatedAt, List<Map<String, Object?>> rows})> _readChildren(
    DatabaseExecutor db,
    _ChildTable table,
    String userId,
    String planId,
  ) async {
    final rows = await db.query(
      table.name,
      where: 'user_id = ? AND plan_id = ?',
      whereArgs: [userId, planId],
      orderBy: table.orderBy,
    );
    var updatedAt = 0;
    final active = <Map<String, Object?>>[];
    for (final row in rows) {
      final stamp = (row['updated_at']! as num).toInt();
      if (stamp > updatedAt) updatedAt = stamp;
      if ((row['is_deleted']! as num).toInt() == 1) continue;
      active.add({for (final column in table.columns) column: row[column]});
    }
    return (updatedAt: updatedAt, rows: active);
  }

  Future<void> _insertRows(
    DatabaseExecutor txn,
    _ChildTable table,
    List<Map<String, Object?>> rows,
    ShiftPlanModel plan,
  ) async {
    for (final row in rows) {
      await txn.insert(table.name, {
        for (final column in table.columns) column: row[column],
        'user_id': plan.userId,
        'plan_id': plan.id,
        'sync_status': 'synced',
        'is_deleted': 0,
      });
    }
  }

  Future<Map<String, SyncStatus>> _pendingChildStatuses(
    DatabaseExecutor db,
    String userId,
  ) async {
    final rows = await db.rawQuery(
      '''
      SELECT plan_id, MAX(CASE sync_status WHEN 'failed' THEN 2 ELSE 1 END) AS level
      FROM (
        SELECT plan_id, sync_status FROM tasks
          WHERE user_id = ? AND sync_status != 'synced'
        UNION ALL
        SELECT plan_id, sync_status FROM time_blocks
          WHERE user_id = ? AND sync_status != 'synced'
        UNION ALL
        SELECT plan_id, sync_status FROM actual_conditions
          WHERE user_id = ? AND sync_status != 'synced'
      )
      GROUP BY plan_id
      ''',
      [userId, userId, userId],
    );
    return {
      for (final row in rows)
        row['plan_id']! as String: (row['level']! as num).toInt() == 2
            ? SyncStatus.failed
            : SyncStatus.pending,
    };
  }

  ShiftPlanModel _withChildStatus(
    ShiftPlanModel model,
    Map<String, SyncStatus> pending,
  ) {
    final childStatus = pending[model.id];
    if (model.syncStatus != SyncStatus.synced || childStatus == null) {
      return model;
    }
    return model.copyWith(syncStatus: childStatus);
  }
}
