import 'package:flutter_test/flutter_test.dart';
import 'package:heatsafe_shift/domain/entities/sync_status.dart';
import 'package:heatsafe_shift/features/alert_settings/data/datasources/alert_profile_local_data_source.dart';
import 'package:heatsafe_shift/features/alert_settings/data/datasources/alert_profile_remote_data_source.dart';
import 'package:heatsafe_shift/features/alert_settings/data/models/alert_profile_model.dart';
import 'package:heatsafe_shift/features/alert_settings/data/repositories/alert_profile_repository_impl.dart';
import 'package:heatsafe_shift/features/alert_settings/domain/entities/alert_defaults.dart';

class _FakeLocal implements AlertProfileLocalDataSource {
  final Map<String, AlertProfileModel> rows = {};

  @override
  Future<AlertProfileModel?> getActive(String userId) async {
    final active = rows.values.where((row) => !row.isDeleted).toList();
    active.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return active.isEmpty ? null : active.first;
  }

  @override
  Future<AlertProfileModel?> getById(String userId, String id) async => rows[id];

  @override
  Future<void> upsert(AlertProfileModel profile) async {
    rows[profile.id] = profile;
  }

  @override
  Future<List<AlertProfileModel>> getUnsynced(String userId) async =>
      rows.values.where((row) => row.syncStatus != SyncStatus.synced).toList();

  @override
  Future<void> markSynced(String userId, String id, int updatedAt) async {
    final row = rows[id]!;
    if (row.updatedAt <= updatedAt) {
      rows[id] = row.copyWith(syncStatus: SyncStatus.synced);
    }
  }

  @override
  Future<void> markFailed(String userId, String id, int updatedAt) async {
    final row = rows[id]!;
    if (row.updatedAt <= updatedAt) {
      rows[id] = row.copyWith(syncStatus: SyncStatus.failed);
    }
  }
}

class _FakeRemote implements AlertProfileRemoteDataSource {
  final Map<String, AlertProfileModel> docs = {};
  bool fail = false;

  @override
  Future<List<AlertProfileModel>> fetchAll(String userId) async {
    if (fail) throw Exception('offline');
    return docs.values.toList();
  }

  @override
  Future<void> upsert(AlertProfileModel profile) async {
    docs[profile.id] = profile;
  }
}

AlertProfileModel _profile({
  String id = 'a',
  String policy = 'Site policy',
  int createdAt = 100,
  int updatedAt = 100,
  SyncStatus syncStatus = SyncStatus.pending,
}) {
  return AlertProfileModel(
    id: id,
    userId: 'user',
    policyName: policy,
    temperatureCaution: AlertDefaults.temperatureCaution,
    temperatureHigh: AlertDefaults.temperatureHigh,
    humidityCaution: AlertDefaults.humidityCaution,
    windLimit: AlertDefaults.windLimit,
    breakRules: AlertDefaults.breakRules,
    hydrationPrompt: AlertDefaults.hydrationPrompt,
    createdAt: createdAt,
    updatedAt: updatedAt,
    syncStatus: syncStatus,
    isDeleted: false,
  );
}

void main() {
  late _FakeLocal local;
  late _FakeRemote remote;
  late AlertProfileRepositoryImpl repository;

  setUp(() {
    local = _FakeLocal();
    remote = _FakeRemote();
    repository = AlertProfileRepositoryImpl(local: local, remote: remote);
  });

  test('pushes an edited profile and marks it synced', () async {
    local.rows['a'] = _profile(updatedAt: 200);
    final report = await repository.sync('user');
    expect(report.pushed, 1);
    expect(remote.docs['a']!.policyName, 'Site policy');
    expect(local.rows['a']!.syncStatus, SyncStatus.synced);
  });

  test('a newer remote profile replaces the local edit', () async {
    local.rows['a'] = _profile(updatedAt: 200);
    remote.docs['a'] = _profile(
      policy: 'Remote policy',
      updatedAt: 300,
      syncStatus: SyncStatus.synced,
    );
    final report = await repository.sync('user');
    expect(report.conflicts, 1);
    expect(local.rows['a']!.policyName, 'Remote policy');
  });

  test('pulls a profile that only exists remotely', () async {
    remote.docs['b'] = _profile(id: 'b', policy: 'From phone', syncStatus: SyncStatus.synced);
    final report = await repository.sync('user');
    expect(report.pulled, 1);
    expect(local.rows['b']!.policyName, 'From phone');
  });

  test('a never-edited default is dropped in favour of the remote profile', () async {
    local.rows['fresh'] = _profile(id: 'fresh', policy: 'Example policy');
    remote.docs['saved'] = _profile(
      id: 'saved',
      policy: 'My policy',
      createdAt: 50,
      updatedAt: 500,
      syncStatus: SyncStatus.synced,
    );
    await repository.sync('user');
    expect(local.rows['fresh']!.isDeleted, isTrue);
    expect(remote.docs.containsKey('fresh'), isFalse);
    final active = await repository.getActiveProfile('user');
    expect(active.policyName, 'My policy');
  });

  test('a never-edited default is pushed when nothing exists remotely', () async {
    local.rows['fresh'] = _profile(id: 'fresh');
    final report = await repository.sync('user');
    expect(report.pushed, 1);
    expect(remote.docs.containsKey('fresh'), isTrue);
  });

  test('marks pending profiles failed when the remote cannot be reached', () async {
    local.rows['a'] = _profile(updatedAt: 200);
    remote.fail = true;
    final report = await repository.sync('user');
    expect(report.failed, 1);
    expect(local.rows['a']!.syncStatus, SyncStatus.failed);
  });
}
