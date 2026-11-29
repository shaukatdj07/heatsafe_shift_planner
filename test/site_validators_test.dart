import 'package:flutter_test/flutter_test.dart';
import 'package:heatsafe_shift/features/sites/domain/validators/site_validators.dart';

void main() {
  group('name', () {
    test('is required', () {
      expect(SiteValidators.name(''), 'Enter a site name.');
      expect(SiteValidators.name('   '), 'Enter a site name.');
      expect(SiteValidators.name(null), 'Enter a site name.');
    });

    test('allows up to 60 characters and rejects 61', () {
      expect(SiteValidators.name('a' * 60), isNull);
      expect(
        SiteValidators.name('a' * 61),
        'Site name must be 60 characters or fewer.',
      );
    });
  });

  group('latitude', () {
    test('requires a number', () {
      expect(SiteValidators.latitude(''), 'Enter a latitude.');
      expect(SiteValidators.latitude('abc'), 'Latitude must be a number.');
      expect(SiteValidators.latitude('NaN'), 'Latitude must be a number.');
    });

    test('must be within -90 and 90', () {
      expect(
        SiteValidators.latitude('120'),
        'Latitude must be between -90 and 90.',
      );
      expect(
        SiteValidators.latitude('-90.1'),
        'Latitude must be between -90 and 90.',
      );
      expect(SiteValidators.latitude('-90'), isNull);
      expect(SiteValidators.latitude('90'), isNull);
      expect(SiteValidators.latitude('31.52'), isNull);
    });

    test('accepts a decimal comma', () {
      expect(SiteValidators.latitude('31,52'), isNull);
      expect(SiteValidators.parseCoordinate('31,52'), 31.52);
    });
  });

  group('longitude', () {
    test('must be within -180 and 180', () {
      expect(
        SiteValidators.longitude('181'),
        'Longitude must be between -180 and 180.',
      );
      expect(SiteValidators.longitude('-180'), isNull);
      expect(SiteValidators.longitude('74.35'), isNull);
    });

    test('requires a number', () {
      expect(SiteValidators.longitude(' '), 'Enter a longitude.');
      expect(SiteValidators.longitude('east'), 'Longitude must be a number.');
    });
  });
}
