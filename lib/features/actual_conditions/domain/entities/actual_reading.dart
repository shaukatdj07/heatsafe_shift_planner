import 'package:equatable/equatable.dart';

import '../../../../domain/entities/sync_status.dart';
import 'actual_input.dart';

class ActualReading extends Equatable {
  const ActualReading({
    required this.id,
    required this.userId,
    required this.planId,
    required this.input,
    required this.updatedAt,
    required this.syncStatus,
  });

  final String id;
  final String userId;
  final String planId;
  final ActualInput input;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  int get hourMinutes => input.hourMinutes;

  @override
  List<Object?> get props => [id, userId, planId, input, updatedAt, syncStatus];
}
