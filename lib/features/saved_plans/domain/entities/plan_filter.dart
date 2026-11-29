import 'package:equatable/equatable.dart';

import '../../../shift_builder/domain/entities/plan_status.dart';

class PlanFilter extends Equatable {
  const PlanFilter({
    this.query = '',
    this.siteId,
    this.status,
    this.from,
    this.to,
  });

  final String query;
  final String? siteId;
  final PlanStatus? status;
  final DateTime? from;
  final DateTime? to;

  bool get hasDateRange => from != null && to != null;

  bool get isActive =>
      query.trim().isNotEmpty ||
      siteId != null ||
      status != null ||
      hasDateRange;

  PlanFilter copyWith({
    String? query,
    String? siteId,
    bool clearSite = false,
    PlanStatus? status,
    bool clearStatus = false,
    DateTime? from,
    DateTime? to,
    bool clearDates = false,
  }) {
    return PlanFilter(
      query: query ?? this.query,
      siteId: clearSite ? null : (siteId ?? this.siteId),
      status: clearStatus ? null : (status ?? this.status),
      from: clearDates ? null : (from ?? this.from),
      to: clearDates ? null : (to ?? this.to),
    );
  }

  @override
  List<Object?> get props => [query, siteId, status, from, to];
}
