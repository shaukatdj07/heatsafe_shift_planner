import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/failures.dart';
import '../../../../domain/entities/sync_status.dart';
import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../../domain/entities/schedule_block.dart';
import '../../domain/repositories/time_block_repository.dart';
import '../datasources/time_block_local_data_source.dart';
import '../models/time_block_model.dart';

class TimeBlockRepositoryImpl implements TimeBlockRepository {
  TimeBlockRepositoryImpl({
    required TimeBlockLocalDataSource local,
    Uuid uuid = const Uuid(),
    DateTime Function()? clock,
  })  : _local = local,
        _uuid = uuid,
        _clock = clock ?? DateTime.now;

  final TimeBlockLocalDataSource _local;
  final Uuid _uuid;
  final DateTime Function() _clock;

  @override
  Future<List<ScheduleBlock>> getBlocks({
    required String userId,
    required String planId,
  }) {
    return _guardLocal(() async {
      final models = await _local.getForPlan(userId, planId);
      return models.map((model) => model.block).toList();
    });
  }

  @override
  Future<void> replaceBlocks({
    required ShiftPlan plan,
    required List<ScheduleBlock> blocks,
  }) {
    return _guardLocal(() async {
      if (blocks.isEmpty) {
        throw const ValidationFailure('There are no blocks to save.');
      }
      final now = _clock().millisecondsSinceEpoch;
      await _local.replaceForPlan(
        userId: plan.userId,
        planId: plan.id,
        blocks: [
          for (var index = 0; index < blocks.length; index++)
            TimeBlockModel(
              id: _uuid.v4(),
              userId: plan.userId,
              planId: plan.id,
              block: blocks[index],
              sortOrder: index,
              updatedAt: now,
              syncStatus: SyncStatus.pending,
            ),
        ],
      );
    });
  }

  Future<T> _guardLocal<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DatabaseException {
      throw const DatabaseFailure();
    }
  }
}
