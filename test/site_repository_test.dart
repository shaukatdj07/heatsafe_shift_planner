
import 'package:flutter_test/flutter_test.dart';
import 'package:heatsafe_shift/core/errors/failures.dart';
import 'package:heatsafe_shift/domain/entities/sync_status.dart';
import 'package:heatsafe_shift/features/sites/data/models/site_model.dart';
import 'package:heatsafe_shift/features/sites/data/repositories/site_repository_impl.dart';
import 'helpers/fake_site_data_sources.dart';

void main() {
  late FakeSiteLocalDataSource local;
  late FakeSiteRemoteDataSource remote;
  late SiteRepositoryImpl repository;
  var tick = 0;

  DateTime clock() =>
      DateTime.fromMillisecondsSinceEpoch(1000000 + (tick++) * 1000);

  setUp(() {
    tick = 0;
    local = FakeSiteLocalDataSource();
    remote = FakeSiteRemoteDataSource();
    repository = SiteRepositoryImpl(local: local, remote: remote, clock: clock);
  });

  Future<String> createBlockC({String userId = 'u1', String name = 'Block C'}) async {
    final site = await repository.createSite(
      userId: userId,
      name: name,
      latitude: 31.52,
      longitude: 74.35,
    );
    return site.id;
  }

  group('local operations', () {
    test('createSite stores a trimmed pending site', () async {
      final site = await repository.createSite(
        userId: 'u1',
        name: '  Block C Site ',
        latitude: 31.52,
        longitude: 74.35,
      );

      expect(site.name, 'Block C Site');
      expect(site.syncStatus, SyncStatus.pending);
      expect(await repository.getSites('u1'), hasLength(1));
    });

    test('createSite rejects duplicate names ignoring case', () async {
      await createBlockC(name: 'Block C');

      await expectLater(
        repository.createSite(
          userId: 'u1',
          name: 'block c',
          latitude: 1,
          longitude: 1,
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (failure) => failure.message,
            'message',
            'A site with this name already exists.',
          ),
        ),
      );
    });

    test('createSite rejects out of range coordinates', () async {
      await expectLater(
        repository.createSite(
          userId: 'u1',
          name: 'Bad',
          latitude: 120,
          longitude: 10,
        ),
        throwsA(
          isA<ValidationFailure>().having(
            (failure) => failure.message,
            'message',
            'Latitude must be between -90 and 90.',
          ),
        ),
      );
      await expectLater(
        repository.createSite(
          userId: 'u1',
          name: 'Bad',
          latitude: 10,
          longitude: 200,
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('the same name is allowed for different users', () async {
      await createBlockC(userId: 'u1');
      await createBlockC(userId: 'u2');

      expect(await repository.getSites('u1'), hasLength(1));
      expect(await repository.getSites('u2'), hasLength(1));
    });

    test('updateSite may keep its own name but not take another site name', () async {
      final firstId = await createBlockC(name: 'Block C');
      await createBlockC(name: 'Garden Depot');
      final first = (await repository.getSites('u1'))
          .firstWhere((site) => site.id == firstId);

      final renamedSameName = await repository.updateSite(
        first.copyWith(latitude: 32),
      );
      expect(renamedSameName.latitude, 32);
      expect(renamedSameName.syncStatus, SyncStatus.pending);

      await expectLater(
        repository.updateSite(first.copyWith(name: 'garden depot')),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('updateSite always moves updatedAt forward', () async {
      final id = await createBlockC();
      final before = local.rows[id]!.updatedAt;
      final site = (await repository.getSites('u1')).single;

      await repository.updateSite(site.copyWith(name: 'Renamed'));

      expect(local.rows[id]!.updatedAt, greaterThan(before));
    });

    test('updateSite fails for a missing site', () async {
      final id = await createBlockC();
      final site = (await repository.getSites('u1')).single;
      await repository.deleteSite(userId: 'u1', siteId: id);

      await expectLater(
        repository.updateSite(site.copyWith(name: 'Anything')),
        throwsA(isA<DatabaseFailure>()),
      );
    });

    test('deleteSite hides the site and keeps a pending tombstone', () async {
      final id = await createBlockC();

      await repository.deleteSite(userId: 'u1', siteId: id);

      expect(await repository.getSites('u1'), isEmpty);
      expect(local.rows[id]!.isDeleted, isTrue);
      expect(local.rows[id]!.syncStatus, SyncStatus.pending);
    });

    test('a deleted name can be used again', () async {
      final id = await createBlockC(name: 'Block C');
      await repository.deleteSite(userId: 'u1', siteId: id);

      await createBlockC(name: 'Block C');

      expect(await repository.getSites('u1'), hasLength(1));
    });

    test('deleteSite cannot touch another user site', () async {
      final id = await createBlockC(userId: 'u1');

      await repository.deleteSite(userId: 'u2', siteId: id);

      expect(await repository.getSites('u1'), hasLength(1));
    });
  });

  group('synchronization', () {
    test('pushes pending sites and marks them synced', () async {
      final id = await createBlockC();

      final report = await repository.sync('u1');

      expect(report.pushed, 1);
      expect(report.failed, 0);
      expect(remote.docs[id]!.name, 'Block C');
      expect(local.rows[id]!.syncStatus, SyncStatus.synced);
    });

    test('an edit after a push is pushed again', () async {
      final id = await createBlockC();
      await repository.sync('u1');
      final site = (await repository.getSites('u1')).single;

      await repository.updateSite(site.copyWith(name: 'Block D'));
      expect(local.rows[id]!.syncStatus, SyncStatus.pending);

      final report = await repository.sync('u1');

      expect(report.pushed, 1);
      expect(remote.docs[id]!.name, 'Block D');
    });

    test('a deletion is pushed as a tombstone', () async {
      final id = await createBlockC();
      await repository.sync('u1');

      await repository.deleteSite(userId: 'u1', siteId: id);
      await repository.sync('u1');

      expect(remote.docs[id]!.isDeleted, isTrue);
    });

    test('the more recent remote edit wins and is reported', () async {
      final id = await createBlockC(name: 'Local name');
      final localModel = local.rows[id]!;
      remote.docs[id] = localModel.copyWith(
        name: 'Remote name',
        updatedAt: localModel.updatedAt + 10000,
        syncStatus: SyncStatus.synced,
      );

      final report = await repository.sync('u1');

      expect(report.conflicts, 1);
      expect(report.pushed, 0);
      final site = (await repository.getSites('u1')).single;
      expect(site.name, 'Remote name');
      expect(site.syncStatus, SyncStatus.synced);
      expect(remote.docs[id]!.name, 'Remote name');
    });

    test('a more recent local edit overwrites an older remote copy', () async {
      final id = await createBlockC(name: 'Local name');
      final localModel = local.rows[id]!;
      remote.docs[id] = localModel.copyWith(
        name: 'Old remote',
        updatedAt: localModel.updatedAt - 5000,
        syncStatus: SyncStatus.synced,
      );

      final report = await repository.sync('u1');

      expect(report.pushed, 1);
      expect(report.conflicts, 0);
      expect(remote.docs[id]!.name, 'Local name');
    });

    test('a failed push is marked failed and retried on the next sync', () async {
      final id = await createBlockC();
      remote.failUpsert = true;

      final failedReport = await repository.sync('u1');

      expect(failedReport.failed, 1);
      expect(local.rows[id]!.syncStatus, SyncStatus.failed);

      remote.failUpsert = false;
      final retryReport = await repository.sync('u1');

      expect(retryReport.pushed, 1);
      expect(local.rows[id]!.syncStatus, SyncStatus.synced);
    });

    test('a failed pull is reported without losing local data', () async {
      await createBlockC();
      remote.failFetchAll = true;

      final report = await repository.sync('u1');

      expect(report.pushed, 1);
      expect(report.failed, 1);
      expect(await repository.getSites('u1'), hasLength(1));
    });

    test('pulls sites created on another device', () async {
      remote.docs['r1'] = const SiteModel(
        id: 'r1',
        userId: 'u1',
        name: 'Garden Depot',
        latitude: 1,
        longitude: 2,
        createdAt: 5,
        updatedAt: 5,
        syncStatus: SyncStatus.synced,
        isDeleted: false,
      );

      final report = await repository.sync('u1');

      expect(report.pulled, 1);
      final site = (await repository.getSites('u1')).single;
      expect(site.name, 'Garden Depot');
      expect(site.syncStatus, SyncStatus.synced);
    });

    test('a remote tombstone removes the site from the list', () async {
      final id = await createBlockC();
      await repository.sync('u1');
      final model = local.rows[id]!;
      remote.docs[id] = model.copyWith(
        isDeleted: true,
        updatedAt: model.updatedAt + 1000,
      );

      await repository.sync('u1');

      expect(await repository.getSites('u1'), isEmpty);
    });

    test('ignores remote records that belong to another user', () async {
      remote.strayDocs.add(
        const SiteModel(
          id: 'x1',
          userId: 'u2',
          name: 'Not mine',
          latitude: 1,
          longitude: 2,
          createdAt: 5,
          updatedAt: 5,
          syncStatus: SyncStatus.synced,
          isDeleted: false,
        ),
      );

      final report = await repository.sync('u1');

      expect(report.pulled, 0);
      expect(await repository.getSites('u1'), isEmpty);
    });

    test('sync with nothing to do reports zeros', () async {
      final report = await repository.sync('u1');

      expect(report.pushed + report.pulled + report.conflicts + report.failed, 0);
    });
  });
}
