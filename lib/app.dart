import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/constants/app_strings.dart';
import 'core/network/connectivity_cubit.dart';
import 'core/routing/app_router.dart';
import 'core/services/injection.dart';
import 'core/theme/app_theme.dart';
import 'features/authentication/presentation/cubit/auth_cubit.dart';
import 'features/authentication/presentation/cubit/auth_state.dart';
import 'features/authentication/presentation/cubit/onboarding_cubit.dart';
import 'features/authentication/presentation/pages/auth_gate.dart';

class HeatSafeApp extends StatefulWidget {
  const HeatSafeApp({super.key});

  @override
  State<HeatSafeApp> createState() => _HeatSafeAppState();
}

class _HeatSafeAppState extends State<HeatSafeApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ConnectivityCubit>(create: (_) => sl<ConnectivityCubit>()),
        BlocProvider<AuthCubit>(create: (_) => sl<AuthCubit>()),
        BlocProvider<OnboardingCubit>(create: (_) => sl<OnboardingCubit>()),
      ],
      child: BlocListener<AuthCubit, AuthState>(
        listenWhen: (previous, current) =>
            previous.status != current.status &&
            current.status != AuthStatus.unknown,
        listener: (_, _) =>
            _navigatorKey.currentState?.popUntil((route) => route.isFirst),
        child: MaterialApp(
          navigatorKey: _navigatorKey,
          title: AppStrings.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: const AuthGate(),
          onGenerateRoute: AppRouter.onGenerateRoute,
        ),
      ),
    );
  }
}
