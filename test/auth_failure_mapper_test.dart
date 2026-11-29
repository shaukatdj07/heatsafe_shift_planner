import 'package:flutter_test/flutter_test.dart';
import 'package:heatsafe_shift/core/errors/failures.dart';
import 'package:heatsafe_shift/features/authentication/data/auth_failure_mapper.dart';

void main() {
  test('wrong credentials share one neutral message', () {
    for (final code in [
      'user-not-found',
      'wrong-password',
      'invalid-credential',
    ]) {
      expect(
        AuthFailureMapper.fromCode(code).message,
        'Incorrect email or password.',
      );
    }
  });

  test('network errors become a NetworkFailure', () {
    expect(
      AuthFailureMapper.fromCode('network-request-failed'),
      isA<NetworkFailure>(),
    );
  });

  test('existing account is explained', () {
    expect(
      AuthFailureMapper.fromCode('email-already-in-use').message,
      'An account already exists for this email. Log in instead.',
    );
  });

  test('unknown codes fall back to a generic message', () {
    expect(
      AuthFailureMapper.fromCode('something-new').message,
      'Something went wrong. Please try again.',
    );
  });
}
