import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/alert_profile_model.dart';

abstract interface class AlertProfileRemoteDataSource {
  Future<List<AlertProfileModel>> fetchAll(String userId);

  Future<void> upsert(AlertProfileModel profile);
}

class FirestoreAlertProfileRemoteDataSource implements AlertProfileRemoteDataSource {
  FirestoreAlertProfileRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _profiles(String userId) =>
      _firestore.collection('users').doc(userId).collection('alertProfiles');

  @override
  Future<List<AlertProfileModel>> fetchAll(String userId) async {
    final snapshot = await _profiles(userId).get();
    final profiles = <AlertProfileModel>[];
    for (final doc in snapshot.docs) {
      try {
        profiles.add(AlertProfileModel.fromFirestore(doc.data()));
      } on Object {
        continue;
      }
    }
    return profiles;
  }

  @override
  Future<void> upsert(AlertProfileModel profile) {
    return _profiles(profile.userId).doc(profile.id).set(profile.toFirestore());
  }
}
