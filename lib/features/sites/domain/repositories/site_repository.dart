import '../entities/site.dart';
import '../entities/sync_report.dart';

abstract interface class SiteRepository {
  Future<List<Site>> getSites(String userId);

  Future<Site> createSite({
    required String userId,
    required String name,
    required double latitude,
    required double longitude,
    String? timezone,
  });

  Future<Site> updateSite(Site site);

  Future<void> deleteSite({required String userId, required String siteId});

  Future<SyncReport> sync(String userId);
}
