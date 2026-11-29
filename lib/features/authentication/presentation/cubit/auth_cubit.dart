import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(const AuthState()) {
    _subscription = _repository.userChanges.listen(
      _onUserChanged,
      onError: (Object _) => _onUserChanged(null),
    );
  }

  final AuthRepository _repository;
  late final StreamSubscription<AppUser?> _subscription;

  void _onUserChanged(AppUser? user) {
    if (isClosed) return;
    emit(
      user == null
          ? state.copyWith(status: AuthStatus.unauthenticated, clearUser: true)
          : state.copyWith(status: AuthStatus.authenticated, user: user),
    );
  }

  Future<void> signIn({required String email, required String password}) {
    return _run(
      () => _repository.signIn(email: email.trim(), password: password),
    );
  }

  Future<void> signUp({required String email, required String password}) {
    return _run(
      () => _repository.signUp(email: email.trim(), password: password),
    );
  }

  Future<void> signOut() => _run(_repository.signOut);

  Future<void> sendPasswordReset(String email) {
    return _run(
      () => _repository.sendPasswordResetEmail(email.trim()),
      resetEmailSent: true,
    );
  }

  void clearFeedback() {
    emit(state.copyWith(clearError: true, resetEmailSent: false));
  }

  Future<void> _run(
    Future<void> Function() action, {
    bool resetEmailSent = false,
  }) async {
    if (state.isBusy) return;
    emit(state.copyWith(isBusy: true, clearError: true, resetEmailSent: false));
    try {
      await action();
      if (isClosed) return;
      emit(state.copyWith(isBusy: false, resetEmailSent: resetEmailSent));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(isBusy: false, errorMessage: failure.message));
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
