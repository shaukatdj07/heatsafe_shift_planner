
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heatsafe_shift/core/errors/failures.dart';
import 'package:heatsafe_shift/core/theme/app_theme.dart';
import 'package:heatsafe_shift/features/sites/presentation/cubit/site_cubit.dart';
import 'package:heatsafe_shift/features/sites/presentation/pages/sites_page.dart';

import 'helpers/fake_connectivity_service.dart';
import 'helpers/fake_site_repository.dart';

Future<FakeSiteRepository> pumpSites(
  WidgetTester tester, {
  bool withSite = false,
}) async {
  final repository = FakeSiteRepository();
  if (withSite) repository.sites.add(fakeSite());
  final connectivity = FakeConnectivityService(connected: true);
  addTearDown(connectivity.dispose);
  await tester.pumpWidget(
    BlocProvider<SiteCubit>(
      create: (_) => SiteCubit(
        repository: repository,
        connectivity: connectivity,
        userId: 'u1',
      ),
      child: MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: SitesPage()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

Future<void> tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(FilledButton, label);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> fillForm(
  WidgetTester tester, {
  String name = 'Garden Depot',
  String latitude = '31.5',
  String longitude = '74.3',
}) async {
  await tester.enterText(find.byType(TextFormField).at(0), name);
  await tester.enterText(find.byType(TextFormField).at(1), latitude);
  await tester.enterText(find.byType(TextFormField).at(2), longitude);
}

void main() {
  testWidgets('shows an empty state with an add action', (tester) async {
    await pumpSites(tester);

    expect(find.text('No sites yet'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Add site'), findsOneWidget);
  });

  testWidgets('lists saved sites with coordinates and sync status',
      (tester) async {
    await pumpSites(tester, withSite: true);

    expect(find.text('Block C Site'), findsOneWidget);
    expect(find.text('31.5200, 74.3500'), findsOneWidget);
    expect(find.text('Waiting to sync'), findsOneWidget);
  });

  testWidgets('deleting asks for confirmation and then removes the site',
      (tester) async {
    await pumpSites(tester, withSite: true);

    await tester.tap(find.byTooltip('Delete Block C Site'));
    await tester.pumpAndSettle();
    expect(find.text('Delete site?'), findsOneWidget);

    await tapButton(tester, 'Delete');

    expect(find.text('Block C Site'), findsNothing);
    expect(find.text('Site deleted.'), findsOneWidget);
  });

  testWidgets('cancelling the delete dialog keeps the site', (tester) async {
    await pumpSites(tester, withSite: true);

    await tester.tap(find.byTooltip('Delete Block C Site'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Block C Site'), findsOneWidget);
  });

  testWidgets('adding a site validates the latitude and then saves',
      (tester) async {
    await pumpSites(tester);

    await tapButton(tester, 'Add site');
    await fillForm(tester, latitude: '120');
    await tapButton(tester, 'Save site');

    expect(find.text('Latitude must be between -90 and 90.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(1), '31.5');
    await tapButton(tester, 'Save site');

    expect(find.text('Garden Depot'), findsOneWidget);
    expect(find.text('Site saved.'), findsOneWidget);
    expect(find.text('Save site'), findsNothing);
  });

  testWidgets('an empty form shows required messages', (tester) async {
    await pumpSites(tester);

    await tapButton(tester, 'Add site');
    await tapButton(tester, 'Save site');

    expect(find.text('Enter a site name.'), findsOneWidget);
    expect(find.text('Enter a latitude.'), findsOneWidget);
    expect(find.text('Enter a longitude.'), findsOneWidget);
  });

  testWidgets('a duplicate name keeps the form open with a banner',
      (tester) async {
    final repository = await pumpSites(tester);
    repository.saveFailure =
        const ValidationFailure('A site with this name already exists.');

    await tapButton(tester, 'Add site');
    await fillForm(tester);
    await tapButton(tester, 'Save site');

    expect(find.text('A site with this name already exists.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Save site'), findsOneWidget);
  });

  testWidgets('tapping a site opens the form with its values', (tester) async {
    await pumpSites(tester, withSite: true);

    await tester.tap(find.text('Block C Site'));
    await tester.pumpAndSettle();

    expect(find.text('Edit site'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Block C Site'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '31.52'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Block D');
    await tapButton(tester, 'Save site');

    expect(find.text('Block D'), findsOneWidget);
    expect(find.text('Block C Site'), findsNothing);
  });
}
