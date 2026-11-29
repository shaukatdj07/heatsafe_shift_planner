import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/site_model.dart';

abstract interface class SiteRemoteDataSource {
  Future<SiteModel?> fetch(String userId, String id);

  Future<List<SiteModel>> fetchAll(String userId);

  Future<void> upsert(SiteModel site);
}

class FirestoreSiteRemoteDataSource implements SiteRemoteDataSource {
  FirestoreSiteRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _sites(String userId) =>
      _firestore.collection('users').doc(userId).collection('sites');

  @override
  Future<SiteModel?> fetch(String userId, String id) async {
    final snapshot = await _sites(userId).doc(id).get();
    final data = snapshot.data();
    return data == null ? null : SiteModel.fromFirestore(data);
  }

  @override
  Future<List<SiteModel>> fetchAll(String userId) async {
    final snapshot = await _sites(userId).get();
    return snapshot.docs
        .map((doc) => SiteModel.fromFirestore(doc.data()))
        .toList();
  }

  @override
  Future<void> upsert(SiteModel site) {
    return _sites(site.userId).doc(site.id).set(site.toFirestore());
  }
}
