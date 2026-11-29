import 'break_rules.dart';

abstract final class AlertDefaults {
  static const String policyName = 'Example policy';
  static const double temperatureCaution = 32;
  static const double temperatureHigh = 36;
  static const double humidityCaution = 60;
  static const double windLimit = 30;
  static const String hydrationPrompt = 'Drink water now and rest in the shade.';
  static const BreakRules breakRules = BreakRules(
    lightMinutes: 5,
    moderateMinutes: 10,
    heavyMinutes: 15,
    cautionExtraMinutes: 5,
    highCautionExtraMinutes: 10,
  );
  static const String disclaimer =
      'These are example values, not a standard. They are not a medical assessment or an official safety rule. Use the thresholds and break rules your own workplace policy requires.';
}
