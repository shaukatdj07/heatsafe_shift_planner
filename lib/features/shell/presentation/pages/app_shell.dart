import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/widgets/connectivity_banner.dart';
import '../../../alert_settings/presentation/pages/settings_page.dart';
import '../../../saved_plans/presentation/pages/saved_plans_page.dart';
import '../../../sites/presentation/pages/sites_page.dart';
import '../cubit/navigation_cubit.dart';
import 'app_tab.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NavigationCubit, AppTab>(
      builder: (context, tab) {
        return Scaffold(
          appBar: AppBar(
            title: AnimatedSwitcher(
              duration: AppMotion.base,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.25),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.centerLeft,
                children: [...previous, if (current != null) current],
              ),
              child: Text(tab.label, key: ValueKey(tab)),
            ),
          ),
          body: Column(
            children: [
              const ConnectivityBanner(),
              Expanded(
                child: _FadeTabStack(
                  index: tab.index,
                  children: const [
                    SavedPlansPage(),
                    SitesPage(),
                    SettingsPage(),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: NavigationBar(
              selectedIndex: tab.index,
              onDestinationSelected: (index) =>
                  context.read<NavigationCubit>().select(AppTab.values[index]),
              destinations: [
                for (final item in AppTab.values)
                  NavigationDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selectedIcon),
                    label: item.label,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FadeTabStack extends StatefulWidget {
  const _FadeTabStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<_FadeTabStack> createState() => _FadeTabStackState();
}

class _FadeTabStackState extends State<_FadeTabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.base,
      value: 1,
    );
  }

  @override
  void didUpdateWidget(_FadeTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(parent: _controller, curve: AppMotion.standard),
      child: IndexedStack(index: widget.index, children: widget.children),
    );
  }
}
