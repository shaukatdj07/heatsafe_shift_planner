import 'package:flutter_test/flutter_test.dart';
import 'package:heatsafe_shift/features/actual_conditions/domain/entities/actual_input.dart';
import 'package:heatsafe_shift/features/actual_conditions/domain/validators/actual_validators.dart';

void main() {
  group('field validators', () {
    test('blank values are allowed', () {
      expect(ActualValidators.temperatureField(''), isNull);
      expect(ActualValidators.humidityField('  '), isNull);
      expect(ActualValidators.windField(null), isNull);
    });

    test('values outside the plausible range are rejected', () {
      expect(ActualValidators.temperatureField('75'), isNotNull);
      expect(ActualValidators.humidityField('101'), isNotNull);
      expect(ActualValidators.humidityField('-1'), isNotNull);
      expect(ActualValidators.windField('-3'), isNotNull);
      expect(ActualValidators.temperatureField('abc'), isNotNull);
    });

    test('valid values pass', () {
      expect(ActualValidators.temperatureField('31.5'), isNull);
      expect(ActualValidators.humidityField('45'), isNull);
      expect(ActualValidators.windField('12'), isNull);
    });
  });

  group('input validator', () {
    test('rejects humidity above 100', () {
      const input = ActualInput(hourMinutes: 540, humidity: 130);
      expect(ActualValidators.input(input), contains('09:00'));
    });

    test('accepts an empty input', () {
      expect(ActualValidators.input(const ActualInput(hourMinutes: 540)), isNull);
    });
  });

  group('tolerance validators', () {
    test('require a positive number within the limit', () {
      expect(ActualValidators.temperatureTolerance(''), isNotNull);
      expect(ActualValidators.temperatureTolerance('0'), isNotNull);
      expect(ActualValidators.temperatureTolerance('25'), isNotNull);
      expect(ActualValidators.temperatureTolerance('2'), isNull);
      expect(ActualValidators.humidityTolerance('10'), isNull);
      expect(ActualValidators.windTolerance('abc'), isNotNull);
    });
  });
}
