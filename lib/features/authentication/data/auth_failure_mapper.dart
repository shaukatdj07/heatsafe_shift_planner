import '../../../core/errors/failures.dart';

abstract final class AuthFailureMapper {
  static Failure fromCode(String code) {
    switch (code) {
      case 'invalid-email':
        return const AuthFailure('Enter a valid email address.');
      case 'user-disabled':
        return const AuthFailure('This account has been disabled.');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return const AuthFailure('Incorrect email or password.');
      case 'email-already-in-use':
        return const AuthFailure(
          'An account already exists for this email. Log in instead.',
        );
      case 'weak-password':
        return const AuthFailure(
          'Choose a stronger password with at least 8 characters.',
        );
      case 'operation-not-allowed':
        return const AuthFailure(
          'Email and password sign-in is not enabled for this project.',
        );
      case 'network-request-failed':
        return const NetworkFailure(
          'No internet connection. Check your connection and try again.',
        );
      case 'too-many-requests':
        return const AuthFailure(
          'Too many attempts. Wait a moment and try again.',
        );
      default:
        return const AuthFailure('Something went wrong. Please try again.');
    }
  }
}
