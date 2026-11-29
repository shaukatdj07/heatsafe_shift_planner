import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/shift_plan_bundle.dart';

abstract interface class ShiftPlanRemoteDataSource {
  Future<ShiftPlanBundle?> fetch(String userId, String id);

  Future<List<ShiftPlanBundle>> fetchAll(String userId);

  Future<void> upsert(ShiftPlanBundle bundle);
}

class FirestoreShiftPlanRemoteDataSource implements ShiftPlanRemoteDataSource {
  FirestoreShiftPlanRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _plans(String userId) =>
      _firestore.collection('users').doc(userId).collection('plans');

  @override
  Future<ShiftPlanBundle?> fetch(String userId, String id) async {
    final snapshot = await _plans(userId).doc(id).get();
    final data = snapshot.data();
    return data == null ? null : ShiftPlanBundle.fromFirestore(data);
  }

  @override
  Future<List<ShiftPlanBundle>> fetchAll(String userId) async {
    final snapshot = await _plans(userId).get();
    final bundles = <ShiftPlanBundle>[];
    for (final doc in snapshot.docs) {
      try {
        bundles.add(ShiftPlanBundle.fromFirestore(doc.data()));
      } on Object {
        continue;
      }
    }
    return bundles;
  }

  @override
  Future<void> upsert(ShiftPlanBundle bundle) {
    return _plans(bundle.plan.userId).doc(bundle.plan.id).set(bundle.toFirestore());
  }
}
