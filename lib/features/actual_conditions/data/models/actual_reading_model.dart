import '../../../../domain/entities/sync_status.dart';
import '../../../shift_builder/domain/shift_time.dart';
import '../../domain/entities/actual_input.dart';
import '../../domain/entities/actual_reading.dart';

class ActualReadingModel {
  const ActualReadingModel({
    required this.id,
    required this.userId,
    required this.planId,
    required this.hourMinutes,
    required this.updatedAt,
    required this.syncStatus,
    required this.isDeleted,
    this.temperature,
    this.humidity,
    this.wind,
  });

  final String id;
  final String userId;
  final String planId;
  final int hourMinutes;
  final double? temperature;
  final double? humidity;
  final double? wind;
  final int updatedAt;
  final SyncStatus syncStatus;
  final bool isDeleted;

  factory ActualReadingModel.fromMap(Map<String, Object?> map) {
    return ActualReadingModel(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      planId: map['plan_id']! as String,
      hourMinutes: ShiftTime.parse(map['hour']! as String) ?? 0,
      temperature: (map['temperature'] as num?)?.toDouble(),
      humidity: (map['humidity'] as num?)?.toDouble(),
      wind: (map['wind'] as num?)?.toDouble(),
      updatedAt: (map['updated_at']! as num).toInt(),
      syncStatus: SyncStatus.fromName(map['sync_status']! as String),
      isDeleted: (map['is_deleted']! as num).toInt() == 1,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'plan_id': planId,
      'hour': ShiftTime.format(hourMinutes),
      'temperature': temperature,
      'humidity': humidity,
      'wind': wind,
      'notes': null,
      'updated_at': updatedAt,
      'sync_status': syncStatus.name,
      'is_deleted': isDeleted ? 1 : 0,
    };
  }

  ActualReadingModel withInput(ActualInput input, {required int updatedAt}) {
    return ActualReadingModel(
      id: id,
      userId: userId,
      planId: planId,
      hourMinutes: hourMinutes,
      temperature: input.temperature,
      humidity: input.humidity,
      wind: input.wind,
      updatedAt: updatedAt,
      syncStatus: SyncStatus.pending,
      isDeleted: false,
    );
  }

  ActualReadingModel asDeleted({required int updatedAt}) {
    return ActualReadingModel(
      id: id,
      userId: userId,
      planId: planId,
      hourMinutes: hourMinutes,
      temperature: temperature,
      humidity: humidity,
      wind: wind,
      updatedAt: updatedAt,
      syncStatus: SyncStatus.pending,
      isDeleted: true,
    );
  }

  ActualInput toInput() {
    return ActualInput(
      hourMinutes: hourMinutes,
      temperature: temperature,
      humidity: humidity,
      wind: wind,
    );
  }

  ActualReading toEntity() {
    return ActualReading(
      id: id,
      userId: userId,
      planId: planId,
      input: toInput(),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updatedAt),
      syncStatus: syncStatus,
    );
  }
}
