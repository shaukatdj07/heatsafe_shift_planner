import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/status_pill.dart';
import '../cubit/onboarding_cubit.dart';

class _OnboardingItem {
  const _OnboardingItem({
    required this.title,
    required this.body,
    required this.illustration,
  });

  final String title;
  final String body;
  final Widget illustration;
}

const List<_OnboardingItem> _items = [
  _OnboardingItem(
    title: 'Plan around the forecast',
    body:
        'Turn hourly temperature, humidity and wind into a shift plan with work blocks, breaks and hydration prompts.',
    illustration: _ForecastIllustration(),
  ),
  _OnboardingItem(
    title: 'Use your own rules',
    body:
        'Set your own caution levels and break rules. The default values are examples only, not a standard.',
    illustration: _RulesIllustration(),
  ),
  _OnboardingItem(
    title: 'Works without internet',
    body:
        'Saved plans, sites and the latest forecast stay available offline. HeatSafe is a planning aid, not a medical or safety assessment.',
    illustration: _OfflineIllustration(),
  ),
];

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _controller = PageController();
  int _page = 0;

  bool get _isLast => _page == _items.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_isLast) {
      context.read<OnboardingCubit>().complete();
      return;
    }
    _controller.nextPage(
      duration: AppMotion.slow,
      curve: AppMotion.emphasized,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: Align(
                alignment: Alignment.centerRight,
                child: AnimatedSwitcher(
                  duration: AppMotion.base,
                  child: _isLast
                      ? const SizedBox.shrink()
                      : Padding(
                          key: const ValueKey('skip'),
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: TextButton(
                            onPressed: () =>
                                context.read<OnboardingCubit>().complete(),
                            child: const Text('Skip'),
                          ),
                        ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _items.length,
                onPageChanged: (index) => setState(() => _page = index),
                itemBuilder: (context, index) =>
                    _OnboardingCard(item: _items[index]),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _items.length; i++)
                  AnimatedContainer(
                    duration: AppMotion.base,
                    curve: AppMotion.standard,
                    width: i == _page ? 28 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: i == _page ? AppColors.primary : AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
                  child: SizedBox(
                    width: double.infinity,
                    child: PrimaryButton(
                      label: _isLast ? 'Get started' : 'Next',
                      icon: _isLast ? null : Icons.arrow_forward,
                      onPressed: _next,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingCard extends StatelessWidget {
  const _OnboardingCard({required this.item});

  final _OnboardingItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              item.illustration,
              const SizedBox(height: AppSpacing.xl),
              Text(item.title, style: textTheme.displayLarge),
              const SizedBox(height: AppSpacing.md),
              Text(
                item.body,
                style: textTheme.bodyLarge
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IllustrationFrame extends StatelessWidget {
  const _IllustrationFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 220,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: child,
    );
  }
}

class _ForecastIllustration extends StatelessWidget {
  const _ForecastIllustration();

  static const List<(String, double, Color)> _bars = [
    ('07', 0.38, AppColors.normal),
    ('09', 0.50, AppColors.normal),
    ('11', 0.66, AppColors.caution),
    ('13', 0.92, AppColors.highCaution),
    ('15', 0.74, AppColors.caution),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _IllustrationFrame(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final bar in _bars)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: bar.$2),
                      duration: AppMotion.slow,
                      curve: AppMotion.emphasized,
                      builder: (context, value, _) => Container(
                        height: 120 * value,
                        decoration: BoxDecoration(
                          color: bar.$3.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      bar.$1,
                      style: textTheme.bodySmall
                          ?.copyWith(color: AppColors.textSecondary),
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

class _RulesIllustration extends StatelessWidget {
  const _RulesIllustration();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget row(String label, String value, PillTone tone) {
      return Row(
        children: [
          Expanded(child: Text(label, style: textTheme.titleMedium)),
          StatusPill(label: value, tone: tone),
        ],
      );
    }

    return _IllustrationFrame(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          row('Caution from', '32 \u00B0C', PillTone.caution),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Divider(),
          ),
          row('High caution from', '36 \u00B0C', PillTone.high),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Divider(),
          ),
          row('Heavy work rest', '15 min per hour', PillTone.neutral),
        ],
      ),
    );
  }
}

class _OfflineIllustration extends StatelessWidget {
  const _OfflineIllustration();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget row(IconData icon, String label) {
      return Row(
        children: [
          Icon(icon, size: 22, color: AppColors.primary),
          const SizedBox(width: AppSpacing.sm + 4),
          Expanded(child: Text(label, style: textTheme.titleMedium)),
          const StatusPill(label: 'Saved', tone: PillTone.normal),
        ],
      );
    }

    return _IllustrationFrame(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: StatusPill(
              label: 'Offline',
              tone: PillTone.caution,
              icon: Icons.cloud_off_outlined,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          row(Icons.event_note_outlined, 'Plans'),
          const SizedBox(height: AppSpacing.md),
          row(Icons.place_outlined, 'Sites'),
          const SizedBox(height: AppSpacing.md),
          row(Icons.thermostat_outlined, 'Latest forecast'),
        ],
      ),
    );
  }
}
