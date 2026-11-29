import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../entities/schedule_block.dart';

abstract interface class TimeBlockRepository {
  Future<List<ScheduleBlock>> getBlocks({
    required String userId,
    required String planId,
  });

  Future<void> replaceBlocks({
    required ShiftPlan plan,
    required List<ScheduleBlock> blocks,
  });
}
