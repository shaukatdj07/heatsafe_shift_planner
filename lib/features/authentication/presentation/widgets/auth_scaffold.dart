import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_mark.dart';
import '../../../../core/widgets/reveal.dart';

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
    this.appBarTitle,
    this.footer,
    super.key,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final String? appBarTitle;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final showBrand = appBarTitle == null;
    return Scaffold(
      appBar: showBrand ? null : AppBar(title: Text(appBarTitle!)),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - AppSpacing.xl),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showBrand) ...[
                        const Reveal(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: BrandMark(size: 64),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      Reveal(
                        delay: const Duration(milliseconds: 60),
                        child: Text(title, style: textTheme.displayLarge),
                      ),
                      const SizedBox(height: AppSpacing.sm + 4),
                      Reveal(
                        delay: const Duration(milliseconds: 120),
                        child: Text(
                          subtitle,
                          style: textTheme.bodyLarge
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Reveal(
                        delay: const Duration(milliseconds: 180),
                        child: child,
                      ),
                      if (footer != null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Reveal(
                          delay: const Duration(milliseconds: 260),
                          child: footer!,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
