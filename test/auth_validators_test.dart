import 'package:flutter_test/flutter_test.dart';
import 'package:heatsafe_shift/features/authentication/domain/validators/auth_validators.dart';

void main() {
  group('email', () {
    test('rejects empty values', () {
      expect(AuthValidators.email(''), 'Enter your email address.');
      expect(AuthValidators.email('   '), 'Enter your email address.');
      expect(AuthValidators.email(null), 'Enter your email address.');
    });

    test('rejects malformed addresses', () {
      expect(AuthValidators.email('worker'), 'Enter a valid email address.');
      expect(AuthValidators.email('worker@site'), 'Enter a valid email address.');
      expect(AuthValidators.email('a b@site.com'), 'Enter a valid email address.');
    });

    test('accepts valid addresses with surrounding spaces', () {
      expect(AuthValidators.email(' worker@example.com '), isNull);
    });
  });

  group('passwords', () {
    test('existing password only needs a value', () {
      expect(AuthValidators.existingPassword(''), 'Enter your password.');
      expect(AuthValidators.existingPassword('abc'), isNull);
    });

    test('new password needs at least 8 characters', () {
      expect(AuthValidators.newPassword(''), 'Enter a password.');
      expect(
        AuthValidators.newPassword('1234567'),
        'Password must be at least 8 characters.',
      );
      expect(AuthValidators.newPassword('12345678'), isNull);
    });

    test('confirmation must match', () {
      expect(AuthValidators.confirmPassword('', 'secret123'), 'Confirm your password.');
      expect(
        AuthValidators.confirmPassword('secret124', 'secret123'),
        'Passwords do not match.',
      );
      expect(AuthValidators.confirmPassword('secret123', 'secret123'), isNull);
    });
  });
}
