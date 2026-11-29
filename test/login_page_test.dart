import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heatsafe_shift/core/errors/failures.dart';
import 'package:heatsafe_shift/core/theme/app_theme.dart';
import 'package:heatsafe_shift/features/authentication/presentation/cubit/auth_cubit.dart';
import 'package:heatsafe_shift/features/authentication/presentation/pages/login_page.dart';

import 'helpers/fake_auth_repository.dart';

Future<FakeAuthRepository> pumpLogin(WidgetTester tester) async {
  final repository = FakeAuthRepository();
  addTearDown(repository.dispose);
  await tester.pumpWidget(
    BlocProvider<AuthCubit>(
      create: (_) => AuthCubit(repository),
      child: MaterialApp(theme: AppTheme.light, home: const LoginPage()),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

Future<void> tapLogin(WidgetTester tester) async {
  final button = find.widgetWithText(FilledButton, 'Log in');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows field errors for an empty form', (tester) async {
    final repository = await pumpLogin(tester);

    await tapLogin(tester);

    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(repository.signInCalls, 0);
  });

  testWidgets('rejects a malformed email', (tester) async {
    final repository = await pumpLogin(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'worker');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    await tapLogin(tester);

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(repository.signInCalls, 0);
  });

  testWidgets('submits valid credentials', (tester) async {
    final repository = await pumpLogin(tester);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'worker@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    await tapLogin(tester);

    expect(repository.signInCalls, 1);
    expect(repository.lastEmail, 'worker@example.com');
  });

  testWidgets('shows the error banner when sign in fails', (tester) async {
    final repository = await pumpLogin(tester);
    repository.failure = const AuthFailure('Incorrect email or password.');

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'worker@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    await tapLogin(tester);

    expect(find.text('Incorrect email or password.'), findsOneWidget);
  });
}
