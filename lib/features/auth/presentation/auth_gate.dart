import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/cubania_logo.dart';
import '../../../core/widgets/cubania_ui.dart';
import '../../home/presentation/home_shell.dart';
import '../application/auth_controller.dart';
import '../application/auth_state.dart';
import 'login_screen.dart';

/// Shows the right screen for the current session state.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);

    return switch (authState) {
      AuthChecking() => const _SplashScreen(),
      AuthSignedOut(:final message) => LoginScreen(initialMessage: message),
      AuthSignedIn(:final student) => HomeShell(student: student),
      AuthRestoreFailed(:final message) => _RestoreFailedScreen(
        message: message,
        onRetry: () =>
            ref.read(authControllerProvider.notifier).restoreSession(),
        onSignOut: () => ref.read(authControllerProvider.notifier).signOut(),
      ),
    };
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CubaniaLogo(height: 180),
            SizedBox(height: 32),
            SizedBox.square(
              dimension: 28,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _RestoreFailedScreen extends StatelessWidget {
  const _RestoreFailedScreen({
    required this.message,
    required this.onRetry,
    required this.onSignOut,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: FeatureIcon(icon: Icons.wifi_off_rounded)),
              const SizedBox(height: 16),
              Text(
                'No pudimos entrar',
                textAlign: TextAlign.center,
                style: CubaniaText.display(34),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: CubaniaText.lead,
              ),
              const SizedBox(height: 24),
              FilledButton(onPressed: onRetry, child: const Text('Reintentar')),
              const SizedBox(height: 8),
              TextButton(onPressed: onSignOut, child: const Text('Salir')),
            ],
          ),
        ),
      ),
    );
  }
}
