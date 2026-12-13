import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/widgets/brand_mark.dart';
import '../../../../core/widgets/reveal.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.86, end: 1),
                    duration: AppMotion.slow,
                    curve: AppMotion.emphasized,
                    builder: (context, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: const BrandMark(size: 88, onDark: true),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Reveal(
                    delay: const Duration(milliseconds: 120),
                    child: Text(
                      AppStrings.appName,
                      textAlign: TextAlign.center,
                      style: textTheme.displayLarge
                          ?.copyWith(color: AppColors.textPrimary),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Reveal(
                    delay: const Duration(milliseconds: 220),
                    child: Text(
                      'A planning aid, not a medical or safety assessment.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge?.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                 SizedBox(
  width: 96,
  child: TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(seconds: 2),
    builder: (context, value, _) => LinearProgressIndicator(
      value: value,
      minHeight: 2,
      color: AppColors.textPrimary,
      backgroundColor: AppColors.onPrimary.withValues(alpha: 0.18),
    ),
  ),
),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
