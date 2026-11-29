import 'dart:async';

import 'package:heatsafe_shift/core/errors/failures.dart';
import 'package:heatsafe_shift/features/authentication/domain/entities/app_user.dart';
import 'package:heatsafe_shift/features/authentication/domain/repositories/auth_repository.dart';


class FakeAuthRepository implements AuthRepository {
  final StreamController<AppUser?> _users =
      StreamController<AppUser?>.broadcast();

  Failure? failure;
  Completer<void>? gate;
  int signInCalls = 0;
  int signUpCalls = 0;
  String? lastEmail;
  String? lastResetEmail;

  @override
  Stream<AppUser?> get userChanges => _users.stream;

  void emitUser(AppUser? user) => _users.add(user);

  Future<void> _perform() async {
    await gate?.future;
    final error = failure;
    if (error != null) throw error;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls++;
    lastEmail = email;
    await _perform();
  }

  @override
  Future<void> signUp({required String email, required String password}) async {
    signUpCalls++;
    lastEmail = email;
    await _perform();
  }

  @override
  Future<void> signOut() async {
    await _perform();
    emitUser(null);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    lastResetEmail = email;
    await _perform();
  }

  Future<void> dispose() => _users.close();
}
