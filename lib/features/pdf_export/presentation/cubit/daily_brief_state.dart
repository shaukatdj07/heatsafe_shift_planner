import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../domain/entities/daily_brief.dart';

enum DailyBriefStatus { loading, ready, failed }

class DailyBriefState extends Equatable {
  const DailyBriefState({
    this.status = DailyBriefStatus.loading,
    this.brief,
    this.bytes,
    this.isBusy = false,
    this.errorMessage,
    this.actionError,
  });

  final DailyBriefStatus status;
  final DailyBrief? brief;
  final Uint8List? bytes;
  final bool isBusy;
  final String? errorMessage;
  final String? actionError;

  DailyBriefState copyWith({
    DailyBriefStatus? status,
    DailyBrief? brief,
    Uint8List? bytes,
    bool? isBusy,
    String? errorMessage,
    String? actionError,
    bool clearActionError = false,
  }) {
    return DailyBriefState(
      status: status ?? this.status,
      brief: brief ?? this.brief,
      bytes: bytes ?? this.bytes,
      isBusy: isBusy ?? this.isBusy,
      errorMessage: errorMessage ?? this.errorMessage,
      actionError: clearActionError ? null : (actionError ?? this.actionError),
    );
  }

  @override
  List<Object?> get props => [
        status,
        brief,
        bytes,
        isBusy,
        errorMessage,
        actionError,
      ];
}
