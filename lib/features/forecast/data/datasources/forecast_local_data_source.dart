import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../../data/datasources/local/app_database.dart';
import '../../domain/entities/forecast_snapshot.dart';
import '../../domain/entities/hourly_forecast.dart';
import '../../domain/entities/weather_source.dart';

abstract interface class ForecastLocalDataSource {
  Future<ForecastSnapshot?> get({
    required String userId,
    required String siteId,
    required WeatherSource source,
  });

  Future<void> upsert({
    required String userId,
    required ForecastSnapshot snapshot,
  });

  Future<void> delete({
    required String userId,
    required String siteId,
    required WeatherSource source,
  });
}

class ForecastLocalDataSourceImpl implements ForecastLocalDataSource {
  ForecastLocalDataSourceImpl(this._database);

  final AppDatabase _database;

  static const String _table = 'forecast_cache';

  static String _id(String siteId, WeatherSource source) =>
      '$siteId:${source.name}';

  @override
  Future<ForecastSnapshot?> get({
    required String userId,
    required String siteId,
    required WeatherSource source,
  }) async {
    final db = await _database.instance;
    final rows = await db.query(
      _table,
      where: 'user_id = ? AND site_id = ? AND source = ?',
      whereArgs: [userId, siteId, source.name],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _decode(rows.first);
  }

  @override
  Future<void> upsert({
    required String userId,
    required ForecastSnapshot snapshot,
  }) async {
    final db = await _database.instance;
    await db.insert(
      _table,
      {
        'id': _id(snapshot.siteId, snapshot.source),
        'user_id': userId,
        'site_id': snapshot.siteId,
        'fetched_at': snapshot.fetchedAt.millisecondsSinceEpoch,
        'source': snapshot.source.name,
        'hourly_json': _encodeHours(snapshot.hours),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> delete({
    required String userId,
    required String siteId,
    required WeatherSource source,
  }) async {
    final db = await _database.instance;
    await db.delete(
      _table,
      where: 'user_id = ? AND site_id = ? AND source = ?',
      whereArgs: [userId, siteId, source.name],
    );
  }

  static String _encodeHours(List<HourlyForecast> hours) {
    return jsonEncode([
      for (final hour in hours)
        {
          't': hour.time.toIso8601String(),
          'c': hour.temperature,
          'h': hour.humidity,
          'w': hour.windSpeed,
          'k': hour.weatherCode,
        },
    ]);
  }

  static ForecastSnapshot? _decode(Map<String, Object?> row) {
    try {
      final decoded = jsonDecode(row['hourly_json']! as String) as List<dynamic>;
      final hours = decoded.map((item) {
        final map = item as Map<String, dynamic>;
        return HourlyForecast(
          time: DateTime.parse(map['t'] as String),
          temperature: (map['c'] as num).toDouble(),
          humidity: (map['h'] as num).toDouble(),
          windSpeed: (map['w'] as num).toDouble(),
          weatherCode: (map['k'] as num?)?.toInt(),
        );
      }).toList();
      return ForecastSnapshot(
        siteId: row['site_id']! as String,
        source: WeatherSource.fromName(row['source']! as String),
        fetchedAt: DateTime.fromMillisecondsSinceEpoch(
          (row['fetched_at']! as num).toInt(),
        ),
        hours: hours,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
