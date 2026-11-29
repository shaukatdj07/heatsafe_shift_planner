

import 'package:flutter_test/flutter_test.dart';
import 'package:heatsafe_shift/core/errors/failures.dart';
import 'package:heatsafe_shift/features/sites/domain/entities/sync_report.dart';
import 'package:heatsafe_shift/features/sites/presentation/cubit/site_cubit.dart';
import 'package:heatsafe_shift/features/sites/presentation/cubit/site_state.dart';
import 'helpers/fake_connectivity_service.dart';
import 'helpers/fake_site_repository.dart';

void main() {
  late FakeSiteRepository repository;
  late FakeConnectivityService connectivity;
  late SiteCubit cubit;

  Future<void> start({bool connected = true}) async {
    connectivity = FakeConnectivityService(connected: connected);
    cubit = SiteCubit(
      repository: repository,
      connectivity: connectivity,
      userId: 'u1',
    );
    await pumpEventQueue();
  }

  setUp(() {
    repository = FakeSiteRepository();
  });

  tearDown(() async {
    await cubit.close();
    await connectivity.dispose();
  });

  test('loads the sites of the current user', () async {
    repository.sites
      ..add(fakeSite(id: 'a', name: 'Block C'))
      ..add(fakeSite(id: 'b', name: 'Other user', userId: 'u2'));

    await start();

    expect(cubit.state.status, SiteLoadStatus.loaded);
    expect(cubit.state.sites.map((site) => site.name), ['Block C']);
  });

  test('a load failure moves to the failed status with a message', () async {
    repository.loadFailure = const DatabaseFailure('Disk error.');

    await start();

    expect(cubit.state.status, SiteLoadStatus.failed);
    expect(cubit.state.errorMessage, 'Disk error.');
  });

  test('createSite adds the site and raises a notice', () async {
    await start();

    final saved = await cubit.createSite(
      name: 'Garden Depot',
      latitude: 31.5,
      longitude: 74.3,
    );

    expect(saved, isTrue);
    expect(cubit.state.sites.single.name, 'Garden Depot');
    expect(cubit.state.notice, 'Site saved.');
    expect(cubit.state.isSaving, isFalse);
  });

  test('a failed save returns false and exposes the message', () async {
    await start();
    repository.saveFailure =
        const ValidationFailure('A site with this name already exists.');

    final saved = await cubit.createSite(
      name: 'Garden Depot',
      latitude: 31.5,
      longitude: 74.3,
    );

    expect(saved, isFalse);
    expect(cubit.state.saveError, 'A site with this name already exists.');
    expect(cubit.state.sites, isEmpty);
    expect(cubit.state.isSaving, isFalse);
  });

  test('clearSaveError removes the save message', () async {
    await start();
    repository.saveFailure = const ValidationFailure('Nope.');
    await cubit.createSite(name: 'A', latitude: 1, longitude: 1);

    cubit.clearSaveError();

    expect(cubit.state.saveError, isNull);
  });

  test('updateSite replaces the stored site', () async {
    repository.sites.add(fakeSite(id: 'a', name: 'Block C'));
    await start();

    final saved = await cubit.updateSite(
      cubit.state.sites.single.copyWith(name: 'Block D'),
    );

    expect(saved, isTrue);
    expect(cubit.state.sites.single.name, 'Block D');
  });

  test('deleteSite removes the site and raises a notice', () async {
    repository.sites.add(fakeSite(id: 'a'));
    await start();

    await cubit.deleteSite('a');

    expect(cubit.state.sites, isEmpty);
    expect(cubit.state.notice, 'Site deleted.');
  });

  test('consumeNotice clears the notice', () async {
    await start();
    await cubit.createSite(name: 'A', latitude: 1, longitude: 1);

    cubit.consumeNotice();

    expect(cubit.state.notice, isNull);
  });

  test('syncs after loading when online', () async {
    await start();

    expect(repository.syncCalls, 1);
  });

  test('does not sync while offline', () async {
    await start(connected: false);

    expect(repository.syncCalls, 0);
    expect(cubit.state.status, SiteLoadStatus.loaded);
  });

  test('syncs again when connectivity returns', () async {
    await start(connected: false);

    connectivity.emit(true);
    await pumpEventQueue();

    expect(repository.syncCalls, 1);
  });

  test('conflicts from sync are explained to the user', () async {
    repository.nextReport = const SyncReport(conflicts: 2);

    await start();

    expect(
      cubit.state.notice,
      '2 site changes from another device were newer and replaced your edit on this device.',
    );
  });

  test('items that failed to sync show a retry banner', () async {
    repository.nextReport = const SyncReport(failed: 1);

    await start();

    expect(cubit.state.errorMessage, isNotNull);
    expect(cubit.state.isSyncing, isFalse);
  });

  test('a clean sync clears an earlier sync error', () async {
    repository.nextReport = const SyncReport(failed: 1);
    await start();
    repository.nextReport = const SyncReport(pushed: 1);

    await cubit.sync();

    expect(cubit.state.errorMessage, isNull);
  });

  test('a sync failure surfaces its message', () async {
    repository.syncFailure = const SyncFailure('Could not reach the server.');

    await start();

    expect(cubit.state.errorMessage, 'Could not reach the server.');
    expect(cubit.state.isSyncing, isFalse);
  });
}
