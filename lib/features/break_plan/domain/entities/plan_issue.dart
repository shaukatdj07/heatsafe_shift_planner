import 'package:equatable/equatable.dart';

enum IssueKind {
  noTasks,
  doesNotFit,
  heavyInHighCaution,
  outsideWindow,
  missingWeather,
}

enum IssueSeverity { warning, error }

class PlanIssue extends Equatable {
  const PlanIssue({
    required this.kind,
    required this.severity,
    required this.message,
  });

  final IssueKind kind;
  final IssueSeverity severity;
  final String message;

  bool get isError => severity == IssueSeverity.error;

  @override
  List<Object?> get props => [kind, severity, message];
}
