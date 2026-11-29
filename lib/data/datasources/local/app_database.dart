import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'database_schema.dart';

class AppDatabase {
  AppDatabase({String? path}) : _path = path;

  final String? _path;
  Future<Database>? _opening;

  Future<Database> get instance => _opening ??= _open();

  Future<Database> _open() async {
    final path =
        _path ?? p.join(await getDatabasesPath(), DatabaseSchema.fileName);
    return openDatabase(
      path,
      version: DatabaseSchema.version,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        for (final statement in DatabaseSchema.createStatements) {
          await db.execute(statement);
        }
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('DROP TABLE IF EXISTS forecast_cache');
          await db.execute(DatabaseSchema.forecastCacheTable);
        }
        if (oldVersion < 3) {
          for (final table in DatabaseSchema.planTableNames) {
            await db.execute('DROP TABLE IF EXISTS $table');
          }
          for (final statement in DatabaseSchema.planStatements) {
            await db.execute(statement);
          }
        }
        if (oldVersion < 4) {
          await db.execute('DROP TABLE IF EXISTS time_blocks');
          await db.execute(DatabaseSchema.timeBlocksTable);
          await db.execute(DatabaseSchema.timeBlocksIndex);
        }
      },
    );
  }

  Future<void> close() async {
    final opening = _opening;
    _opening = null;
    if (opening != null) {
      await (await opening).close();
    }
  }
}
