import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:heatsafe_shift/core/errors/failures.dart';
import 'package:heatsafe_shift/features/authentication/domain/entities/app_user.dart';
import 'package:heatsafe_shift/features/authentication/presentation/cubit/auth_cubit.dart';
import 'package:heatsafe_shift/features/authentication/presentation/cubit/auth_state.dart';

import 'helpers/fake_auth_repository.dart';

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeAuthRepository repository;
  late AuthCubit cubit;

  setUp(() {
    repository = FakeAuthRepository();
    cubit = AuthCubit(repository);
  });

  tearDown(() async {
    await cubit.close();
    await repository.dispose();
  });

  test('starts with an unknown status', () {
    expect(cubit.state.status, AuthStatus.unknown);
  });

  test('becomes authenticated when a user is emitted', () async {
    repository.emitUser(const AppUser(uid: 'u1', email: 'worker@example.com'));
    await settle();

    expect(cubit.state.status, AuthStatus.authenticated);
    expect(cubit.state.user?.email, 'worker@example.com');
  });

  test('becomes unauthenticated and clears the user on null', () async {
    repository.emitUser(const AppUser(uid: 'u1', email: 'worker@example.com'));
    await settle();
    repository.emitUser(null);
    await settle();

    expect(cubit.state.status, AuthStatus.unauthenticated);
    expect(cubit.state.user, isNull);
  });

  test('signIn trims the email before calling the repository', () async {
    await cubit.signIn(email: '  worker@example.com ', password: 'secret123');

    expect(repository.lastEmail, 'worker@example.com');
    expect(cubit.state.isBusy, isFalse);
    expect(cubit.state.errorMessage, isNull);
  });

  test('signIn failure exposes the message and stops busy', () async {
    repository.failure = const AuthFailure('Incorrect email or password.');

    await cubit.signIn(email: 'worker@example.com', password: 'secret123');

    expect(cubit.state.errorMessage, 'Incorrect email or password.');
    expect(cubit.state.isBusy, isFalse);
  });

  test('a second submit is ignored while one is running', () async {
    final gate = Completer<void>();
    repository.gate = gate;

    final first = cubit.signIn(email: 'a@b.co', password: 'secret123');
    final second = cubit.signIn(email: 'a@b.co', password: 'secret123');
    expect(cubit.state.isBusy, isTrue);

    gate.complete();
    await Future.wait([first, second]);

    expect(repository.signInCalls, 1);
    expect(cubit.state.isBusy, isFalse);
  });

  test('signUp failure exposes the message', () async {
    repository.failure =
        const AuthFailure('An account already exists for this email. Log in instead.');

    await cubit.signUp(email: 'worker@example.com', password: 'secret123');

    expect(repository.signUpCalls, 1);
    expect(
      cubit.state.errorMessage,
      'An account already exists for this email. Log in instead.',
    );
  });

  test('password reset success sets the notice flag', () async {
    await cubit.sendPasswordReset(' worker@example.com ');

    expect(repository.lastResetEmail, 'worker@example.com');
    expect(cubit.state.resetEmailSent, isTrue);
  });

  test('clearFeedback removes the error and the notice', () async {
    repository.failure = const AuthFailure('Something went wrong.');
    await cubit.signIn(email: 'worker@example.com', password: 'secret123');

    cubit.clearFeedback();

    expect(cubit.state.errorMessage, isNull);
    expect(cubit.state.resetEmailSent, isFalse);
  });

  test('signOut returns to unauthenticated', () async {
    repository.emitUser(const AppUser(uid: 'u1', email: 'worker@example.com'));
    await settle();

    await cubit.signOut();
    await settle();

    expect(cubit.state.status, AuthStatus.unauthenticated);
  });
}
