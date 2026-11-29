import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'empty_state.dart';

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Scaffold(
        body: SafeArea(
          child: EmptyState(
            icon: Icons.error_outline,
            title: 'The app could not start',
            message:
                'Check your internet connection and try again. Your saved data is not affected.',
            action: FilledButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ),
        ),
      ),
    );
  }
}
