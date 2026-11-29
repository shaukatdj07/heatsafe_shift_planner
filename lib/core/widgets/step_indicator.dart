import 'package:flutter/material.dart';

import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';

class StepIndicator extends StatelessWidget {
  const StepIndicator({
    required this.steps,
    required this.currentIndex,
    super.key,
  });

  final List<String> steps;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      label: 'Step ${currentIndex + 1} of ${steps.length}: ${steps[currentIndex]}',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < steps.length; i++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: i < steps.length - 1 ? AppSpacing.sm : 0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedContainer(
                      duration: AppMotion.base,
                      curve: AppMotion.standard,
                      height: 4,
                      decoration: BoxDecoration(
                        color: i <= currentIndex
                            ? AppColors.primary
                            : AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AnimatedDefaultTextStyle(
                      duration: AppMotion.base,
                      style: (textTheme.bodySmall ?? const TextStyle()).copyWith(
                        fontWeight:
                            i == currentIndex ? FontWeight.w700 : FontWeight.w500,
                        color: i == currentIndex
                            ? AppColors.textPrimary
                            : AppColors.textTertiary,
                      ),
                      child: Text(
                        steps[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
