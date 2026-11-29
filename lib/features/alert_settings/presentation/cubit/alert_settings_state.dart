import 'package:equatable/equatable.dart';

import '../../domain/entities/alert_profile.dart';

enum AlertSettingsStatus { loading, loaded, failed }

class AlertSettingsState extends Equatable {
  const AlertSettingsState({
    this.status = AlertSettingsStatus.loading,
    this.profile,
    this.isSaving = false,
    this.errorMessage,
    this.saveError,
    this.notice,
  });

  final AlertSettingsStatus status;
  final AlertProfile? profile;
  final bool isSaving;
  final String? errorMessage;
  final String? saveError;
  final String? notice;

  AlertSettingsState copyWith({
    AlertSettingsStatus? status,
    AlertProfile? profile,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
    String? saveError,
    bool clearSaveError = false,
    String? notice,
    bool clearNotice = false,
  }) {
    return AlertSettingsState(
      status: status ?? this.status,
      profile: profile ?? this.profile,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      saveError: clearSaveError ? null : (saveError ?? this.saveError),
      notice: clearNotice ? null : (notice ?? this.notice),
    );
  }

  @override
  List<Object?> get props => [
        status,
        profile,
        isSaving,
        errorMessage,
        saveError,
        notice,
      ];
}
