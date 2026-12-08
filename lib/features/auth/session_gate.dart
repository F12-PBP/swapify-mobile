import 'package:flutter/material.dart';

import '../../core/navigation/navigation_shell.dart';
import '../../core/motion/app_motion.dart';
import '../catalog/screens/clothing_form_page.dart';
import '../profile/profile_forms.dart';
import 'auth_page.dart';
import 'session_controller.dart';
import 'setup_complete_page.dart';

class SessionGate extends StatefulWidget {
  const SessionGate({super.key, required this.session});
  final SessionController session;
  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  bool wasOnboarding = false;
  bool completionDismissed = false;
  @override
  void initState() {
    super.initState();
    widget.session.initialize();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) => AnimatedSwitcher(
      duration: AppMotion.duration(context, AppMotion.transition),
      switchInCurve: AppMotion.curve,
      switchOutCurve: Curves.easeIn,
      child: _screen(),
    ),
  );

  Widget _screen() {
    final session = widget.session;
    if (session.loading) {
      return const Scaffold(
        key: ValueKey('loading'),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (session.startupError != null) {
      return Scaffold(
        key: const ValueKey('startup-error'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(session.startupError!),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: session.initialize,
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (session.profile == null) {
      wasOnboarding = false;
      completionDismissed = false;
      return AuthPage(key: const ValueKey('auth'), session: session);
    }
    if (!session.profile!.onboardingCompleted) {
      wasOnboarding = true;
      return OnboardingPage(
        key: const ValueKey('onboarding'),
        session: session,
      );
    }
    if (wasOnboarding && !completionDismissed) {
      return SetupCompletePage(
        key: const ValueKey('setup-complete'),
        name: session.profile!.displayName,
        onContinue: () => setState(() => completionDismissed = true),
        onList: () {
          setState(() => completionDismissed = true);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ClothingFormPage(api: session.api),
              ),
            );
          });
        },
      );
    }
    return NavigationShell(key: const ValueKey('home'), session: session);
  }
}
