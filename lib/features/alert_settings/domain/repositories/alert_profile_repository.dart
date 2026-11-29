import '../../../sites/domain/entities/sync_report.dart';
import '../entities/alert_profile.dart';

abstract interface class AlertProfileRepository {
  Stream<void> get changes;

  Future<AlertProfile> getActiveProfile(String userId);

  Future<AlertProfile> saveProfile(AlertProfile profile);

  Future<AlertProfile> resetToDefaults(String userId);

  Future<SyncReport> sync(String userId);
}
