
import 'package:heatsafe_shift/core/errors/failures.dart';
import 'package:heatsafe_shift/domain/entities/sync_status.dart';
import 'package:heatsafe_shift/features/sites/domain/entities/site.dart';
import 'package:heatsafe_shift/features/sites/domain/entities/sync_report.dart';
import 'package:heatsafe_shift/features/sites/domain/repositories/site_repository.dart';

Site fakeSite({
  String id = 's1',
  String userId = 'u1',
  String name = 'Block C Site',
  double latitude = 31.52,
  double longitude = 74.35,
  SyncStatus syncStatus = SyncStatus.pending,
}) {
  return Site(
    id: id,
    userId: userId,
    name: name,
    latitude: latitude,
    longitude: longitude,
    createdAt: DateTime(2026, 11, 9),
    updatedAt: DateTime(2026, 11, 9),
    syncStatus: syncStatus,
  );
}

class FakeSiteRepository implements SiteRepository {
  final List<Site> sites = [];
  Failure? loadFailure;
  Failure? saveFailure;
  Failure? syncFailure;
  SyncReport nextReport = const SyncReport();
  int syncCalls = 0;
  //int _nextId = 0;

  @override
  Future<List<Site>> getSites(String userId) async {
    final failure = loadFailure;
    if (failure != null) throw failure;
    return sites.where((site) => site.userId == userId).toList();
  }

  @override
  Future<Site> updateSite(Site site) async {
    final failure = saveFailure;
    if (failure != null) throw failure;
    final index = sites.indexWhere((item) => item.id == site.id);
    sites[index] = site;
    return site;
  }

  @override
  Future<void> deleteSite({
    required String userId,
    required String siteId,
  }) async {
    sites.removeWhere((site) => site.id == siteId && site.userId == userId);
  }

  @override
  Future<SyncReport> sync(String userId) async {
    syncCalls++;
    final failure = syncFailure;
    if (failure != null) throw failure;
    return nextReport;
  }

  @override
  Future<Site> createSite({required String userId, required String name, required double latitude, required double longitude, String? timezone}) {
    throw UnimplementedError();
  }
}
