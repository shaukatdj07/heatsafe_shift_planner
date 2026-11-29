import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../auth_failure_mapper.dart';
import '../datasources/firebase_auth_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._dataSource);

  final FirebaseAuthDataSource _dataSource;

  @override
  Stream<AppUser?> get userChanges => _dataSource.userChanges.map(_toUser);

  AppUser? _toUser(User? user) =>
      user == null ? null : AppUser(uid: user.uid, email: user.email ?? '');

  @override
  Future<void> signUp({required String email, required String password}) =>
      _guard(() => _dataSource.signUp(email: email, password: password));

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(() => _dataSource.signIn(email: email, password: password));

  @override
  Future<void> signOut() => _guard(_dataSource.signOut);

  @override
  Future<void> sendPasswordResetEmail(String email) =>
      _guard(() => _dataSource.sendPasswordResetEmail(email));

  Future<void> _guard(Future<Object?> Function() action) async {
    try {
      await action();
    } on FirebaseException catch (error) {
      throw AuthFailureMapper.fromCode(error.code);
    }
  }
}
