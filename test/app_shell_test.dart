import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heatsafe_shift/core/network/connectivity_cubit.dart';
import 'package:heatsafe_shift/core/network/connectivity_service.dart';
import 'package:heatsafe_shift/core/theme/app_theme.dart';
import 'package:heatsafe_shift/features/authentication/domain/entities/app_user.dart';
import 'package:heatsafe_shift/features/authentication/presentation/cubit/auth_cubit.dart';
import 'package:heatsafe_shift/features/shell/presentation/cubit/navigation_cubit.dart';
import 'package:heatsafe_shift/features/shell/presentation/pages/app_shell.dart';
import 'package:heatsafe_shift/features/sites/presentation/cubit/site_cubit.dart' show SiteCubit;

import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_connectivity_service.dart';
import 'helpers/fake_site_repository.dart';

class ShellHarness {
  ShellHarness({required this.connectivity, required this.auth});

  final FakeConnectivityService connectivity;
  final FakeAuthRepository auth;
}

Future<ShellHarness> pumpShell(
  WidgetTester tester, {
  required bool connected,
}) async {
  final connectivity = FakeConnectivityService(connected: connected);
  final auth = FakeAuthRepository();
  final sites = FakeSiteRepository();
  addTearDown(connectivity.dispose);
  addTearDown(auth.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<ConnectivityCubit>(
          create: (_) => ConnectivityCubit(connectivity as ConnectivityService),
        ),
        BlocProvider<NavigationCubit>(create: (_) => NavigationCubit()),
        BlocProvider<AuthCubit>(create: (_) => AuthCubit(auth)),
        BlocProvider<SiteCubit>(
          create: (_) => SiteCubit(
            repository: sites,
            connectivity: ConnectivityService,
            userId: 'u1',
          ),
        ),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const AppShell()),
    ),
  );
  await tester.pumpAndSettle();
  return ShellHarness(connectivity: connectivity, auth: auth);
}

Finder appBarTitle(String text) => find.descendant(
      of: find.byType(AppBar),
      matching: find.text(text),
    );

void main() {
  testWidgets('starts on Plans and shows its empty state', (tester) async {
    await pumpShell(tester, connected: true);

    expect(appBarTitle('Plans'), findsOneWidget);
    expect(find.text('No plans yet'), findsOneWidget);
  });

  testWidgets('bottom navigation switches between the three sections',
      (tester) async {
    await pumpShell(tester, connected: true);

    await tester.tap(find.text('Sites'));
    await tester.pumpAndSettle();
    expect(appBarTitle('Sites'), findsOneWidget);
    expect(find.text('No sites yet'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(appBarTitle('Settings'), findsOneWidget);
    expect(find.text('Weather data by Open-Meteo.com'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
  });

  testWidgets('settings shows the signed in email', (tester) async {
    final harness = await pumpShell(tester, connected: true);

    harness.auth
        .emitUser(const AppUser(uid: 'u1', email: 'worker@example.com'));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('worker@example.com'), findsOneWidget);
  });

  testWidgets('hides the offline banner while online', (tester) async {
    await pumpShell(tester, connected: true);

    expect(find.textContaining('Offline'), findsNothing);
  });

  testWidgets('shows the offline banner when connectivity is lost',
      (tester) async {
    final harness = await pumpShell(tester, connected: true);

    harness.connectivity.emit(false);
    await tester.pumpAndSettle();

    expect(find.textContaining('Offline'), findsOneWidget);
  });

  testWidgets('shows the offline banner when starting offline',
      (tester) async {
    await pumpShell(tester, connected: false);

    expect(find.textContaining('Offline'), findsOneWidget);
  });
}
