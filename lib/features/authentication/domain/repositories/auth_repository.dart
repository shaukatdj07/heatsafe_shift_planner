import '../entities/app_user.dart';

abstract interface class AuthRepository {
  Stream<AppUser?> get userChanges;

  Future<void> signUp({required String email, required String password});

  Future<void> signIn({required String email, required String password});

  Future<void> signOut();

  Future<void> sendPasswordResetEmail(String email);
}
