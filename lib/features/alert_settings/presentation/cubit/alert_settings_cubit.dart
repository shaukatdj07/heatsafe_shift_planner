import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/alert_profile.dart';
import '../../domain/repositories/alert_profile_repository.dart';
import 'alert_settings_state.dart';

class AlertSettingsCubit extends Cubit<AlertSettingsState> {
  AlertSettingsCubit({
    required AlertProfileRepository repository,
    required String userId,
  })  : _repository = repository,
        _userId = userId,
        super(const AlertSettingsState()) {
    _subscription = _repository.changes.listen((_) => unawaited(_refresh()));
    unawaited(load());
  }

  final AlertProfileRepository _repository;
  final String _userId;
  late final StreamSubscription<void> _subscription;

  String get userId => _userId;

  Future<void> load() async {
    if (state.status != AlertSettingsStatus.loaded) {
      emit(const AlertSettingsState());
    }
    await _refresh();
  }

  Future<bool> save(AlertProfile profile) {
    return _run(
      () => _repository.saveProfile(profile),
      notice: 'Alert settings saved.',
    );
  }

  Future<bool> resetToDefaults() {
    return _run(
      () => _repository.resetToDefaults(_userId),
      notice: 'Alert settings reset to the example values.',
    );
  }

  void clearSaveError() => emit(state.copyWith(clearSaveError: true));

  void consumeNotice() => emit(state.copyWith(clearNotice: true));

  Future<void> _refresh() async {
    try {
      final profile = await _repository.getActiveProfile(_userId);
      if (isClosed) return;
      emit(
        state.copyWith(
          status: AlertSettingsStatus.loaded,
          profile: profile,
          clearError: true,
        ),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      if (state.profile == null) {
        emit(
          state.copyWith(
            status: AlertSettingsStatus.failed,
            errorMessage: failure.message,
          ),
        );
      } else {
        emit(state.copyWith(errorMessage: failure.message));
      }
    }
  }

  Future<bool> _run(
    Future<AlertProfile> Function() action, {
    required String notice,
  }) async {
    if (state.isSaving) return false;
    emit(state.copyWith(isSaving: true, clearSaveError: true));
    try {
      final profile = await action();
      if (isClosed) return true;
      emit(
        state.copyWith(
          isSaving: false,
          status: AlertSettingsStatus.loaded,
          profile: profile,
          notice: notice,
          clearError: true,
        ),
      );
      return true;
    } on Failure catch (failure) {
      if (!isClosed) {
        emit(state.copyWith(isSaving: false, saveError: failure.message));
      }
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
