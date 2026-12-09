import 'package:flutter/material.dart';

import '../../core/navigation/navigation_shell.dart';
import '../../core/motion/app_motion.dart';
import '../../core/motion/page_motion.dart';
import '../catalog/screens/clothing_form_page.dart';
import '../profile/profile_forms.dart';
import 'auth_page.dart';
import 'auth_widgets.dart' show darkRed;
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

  /// Screens drawn as a red header over a white sheet. They swap like a
  /// drawer (see [PageMotion]); every other screen cross-fades.
  static const _sheetScreens = {'auth', 'onboarding', 'setup-complete'};

  static Widget _transition(Widget child, Animation<double> animation) {
    final key = child.key;
    return key is ValueKey<String> && _sheetScreens.contains(key.value)
        ? PageMotion.transition(child, animation)
        : FadeTransition(
            opacity: animation.drive(
              CurveTween(curve: const Interval(0, .6, curve: Curves.easeOut)),
            ),
            child: child,
          );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) => ColoredBox(
      color: darkRed,
      child: AnimatedSwitcher(
        duration: AppMotion.duration(context, AppMotion.sheet),
        switchInCurve: Curves.linear,
        switchOutCurve: Curves.linear,
        transitionBuilder: _transition,
        child: _screen(),
      ),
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
