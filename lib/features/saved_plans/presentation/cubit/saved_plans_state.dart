import 'package:equatable/equatable.dart';

import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../../domain/entities/plan_filter.dart';

enum SavedPlansStatus { loading, loaded, failed }

class SavedPlansState extends Equatable {
  const SavedPlansState({
    this.status = SavedPlansStatus.loading,
    this.plans = const [],
    this.filter = const PlanFilter(),
    this.isSyncing = false,
    this.errorMessage,
    this.syncError,
    this.notice,
    this.actionError,
  });

  final SavedPlansStatus status;
  final List<ShiftPlan> plans;
  final PlanFilter filter;
  final bool isSyncing;
  final String? errorMessage;
  final String? syncError;
  final String? notice;
  final String? actionError;

  SavedPlansState copyWith({
    SavedPlansStatus? status,
    List<ShiftPlan>? plans,
    PlanFilter? filter,
    bool? isSyncing,
    String? errorMessage,
    bool clearError = false,
    String? syncError,
    bool clearSyncError = false,
    String? notice,
    String? actionError,
    bool clearMessages = false,
  }) {
    return SavedPlansState(
      status: status ?? this.status,
      plans: plans ?? this.plans,
      filter: filter ?? this.filter,
      isSyncing: isSyncing ?? this.isSyncing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      syncError: clearSyncError ? null : (syncError ?? this.syncError),
      notice: clearMessages ? null : (notice ?? this.notice),
      actionError: clearMessages ? null : (actionError ?? this.actionError),
    );
  }

  @override
  List<Object?> get props => [
        status,
        plans,
        filter,
        isSyncing,
        errorMessage,
        syncError,
        notice,
        actionError,
      ];
}
