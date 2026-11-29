import 'package:equatable/equatable.dart';
import '../../domain/entities/app_user.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.isBusy = false,
    this.errorMessage,
    this.resetEmailSent = false,
  });

  final AuthStatus status;
  final AppUser? user;
  final bool isBusy;
  final String? errorMessage;
  final bool resetEmailSent;

  AuthState copyWith({
    AuthStatus? status,
    AppUser? user,
    bool clearUser = false,
    bool? isBusy,
    String? errorMessage,
    bool clearError = false,
    bool? resetEmailSent,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isBusy: isBusy ?? this.isBusy,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      resetEmailSent: resetEmailSent ?? this.resetEmailSent,
    );
  }

  @override
  List<Object?> get props => [status, user, isBusy, errorMessage, resetEmailSent];
}
