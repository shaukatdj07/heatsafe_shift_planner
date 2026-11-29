import 'package:equatable/equatable.dart';

import '../../domain/entities/site.dart';

enum SiteLoadStatus { loading, loaded, failed }

class SiteState extends Equatable {
  const SiteState({
    this.status = SiteLoadStatus.loading,
    this.sites = const [],
    this.isSaving = false,
    this.isSyncing = false,
    this.errorMessage,
    this.saveError,
    this.notice,
  });

  final SiteLoadStatus status;
  final List<Site> sites;
  final bool isSaving;
  final bool isSyncing;
  final String? errorMessage;
  final String? saveError;
  final String? notice;

  SiteState copyWith({
    SiteLoadStatus? status,
    List<Site>? sites,
    bool? isSaving,
    bool? isSyncing,
    String? errorMessage,
    bool clearError = false,
    String? saveError,
    bool clearSaveError = false,
    String? notice,
    bool clearNotice = false,
  }) {
    return SiteState(
      status: status ?? this.status,
      sites: sites ?? this.sites,
      isSaving: isSaving ?? this.isSaving,
      isSyncing: isSyncing ?? this.isSyncing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      saveError: clearSaveError ? null : (saveError ?? this.saveError),
      notice: clearNotice ? null : (notice ?? this.notice),
    );
  }

  @override
  List<Object?> get props => [
        status,
        sites,
        isSaving,
        isSyncing,
        errorMessage,
        saveError,
        notice,
      ];
}
