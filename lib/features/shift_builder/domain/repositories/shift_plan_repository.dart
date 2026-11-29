import '../../../sites/domain/entities/sync_report.dart';
import '../entities/plan_status.dart';
import '../entities/shift_plan.dart';

abstract interface class ShiftPlanRepository {
  Stream<void> get changes;

  void notifyChanged();

  Future<List<ShiftPlan>> getPlans(String userId);

  Future<ShiftPlan> createPlan({
    required String userId,
    required String siteId,
    required String name,
    required DateTime date,
    required int startMinutes,
    required int endMinutes,
    String? crewNote,
    DateTime? forecastFetchedAt,
  });

  Future<ShiftPlan> updatePlan(ShiftPlan plan);

  Future<void> deletePlan({required String userId, required String planId});

  Future<ShiftPlan> duplicatePlan({
    required ShiftPlan source,
    required DateTime date,
  });

  Future<ShiftPlan> setStatus({
    required ShiftPlan plan,
    required PlanStatus status,
  });

  Future<bool> hasPlanAtSameTime({
    required String userId,
    required String siteId,
    required DateTime date,
    required int startMinutes,
    required int endMinutes,
    String? excludePlanId,
  });

  Future<SyncReport> sync(String userId);
}
