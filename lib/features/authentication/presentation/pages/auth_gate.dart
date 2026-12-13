import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/injection.dart';
import '../../../alert_settings/presentation/cubit/alert_settings_cubit.dart';
import '../../../saved_plans/presentation/cubit/saved_plans_cubit.dart';
import '../../../shell/presentation/cubit/navigation_cubit.dart';
import '../../../sites/presentation/cubit/site_cubit.dart';
import '../../../shell/presentation/pages/app_shell.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import '../cubit/onboarding_cubit.dart';
import 'login_page.dart';
import 'onboarding_page.dart';
import 'splash_page.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  static const Duration _minSplash = Duration(seconds: 2);

  bool _splashDone = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_minSplash, () {
      if (mounted) setState(() => _splashDone = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    if (!_splashDone) return const SplashPage();

    final status = context.select((AuthCubit cubit) => cubit.state.status);
    final userId = context.select((AuthCubit cubit) => cubit.state.user?.uid);
    final onboardingCompleted =
        context.select((OnboardingCubit cubit) => cubit.state);

    switch (status) {
      case AuthStatus.unknown:
        return const SplashPage();
      case AuthStatus.authenticated:
        if (userId == null) return const SplashPage();
        return MultiBlocProvider(
          key: ValueKey(userId),
          providers: [
            BlocProvider<NavigationCubit>(create: (_) => NavigationCubit()),
            BlocProvider<SiteCubit>(
              create: (_) => sl<SiteCubit>(param1: userId),
            ),
            BlocProvider<AlertSettingsCubit>(
              create: (_) => sl<AlertSettingsCubit>(param1: userId),
            ),
            BlocProvider<SavedPlansCubit>(
              create: (_) => sl<SavedPlansCubit>(param1: userId),
            ),
          ],
          child: const AppShell(),
        );
      case AuthStatus.unauthenticated:
        return onboardingCompleted ? const LoginPage() : const OnboardingPage();
    }
  }
}
