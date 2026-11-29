import 'package:flutter/material.dart';

abstract final class AppTextStyles {
  static const String serif = 'DMSerifDisplay';
  static const String sans = 'IBMPlexSans';

  static const TextStyle display = TextStyle(
    fontFamily: serif,
    fontSize: 32,
    fontWeight: FontWeight.w400,
    height: 1.18,
    letterSpacing: -0.3,
  );
  static const TextStyle heading = TextStyle(
    fontFamily: serif,
    fontSize: 24,
    fontWeight: FontWeight.w400,
    height: 1.25,
    letterSpacing: -0.15,
  );
  static const TextStyle subheading = TextStyle(
    fontFamily: sans,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: -0.1,
  );
  static const TextStyle body = TextStyle(
    fontFamily: sans,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );
  static const TextStyle bodyStrong = TextStyle(
    fontFamily: sans,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.5,
  );
  static const TextStyle secondary = TextStyle(
    fontFamily: sans,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );
  static const TextStyle caption = TextStyle(
    fontFamily: sans,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.35,
    letterSpacing: 0.2,
  );
  static const TextStyle overline = TextStyle(
    fontFamily: sans,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.35,
    letterSpacing: 1.2,
  );

  static const TextTheme textTheme = TextTheme(
    displayLarge: display,
    headlineMedium: heading,
    titleLarge: subheading,
    titleMedium: bodyStrong,
    bodyLarge: body,
    bodyMedium: secondary,
    bodySmall: caption,
    labelLarge: bodyStrong,
    labelMedium: caption,
    labelSmall: overline,
  );
}
