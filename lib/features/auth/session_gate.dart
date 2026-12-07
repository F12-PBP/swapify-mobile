import 'package:flutter/material.dart';

import '../../core/navigation/navigation_shell.dart';
import '../profile/profile_forms.dart';
import 'auth_page.dart';
import 'session_controller.dart';

class SessionGate extends StatefulWidget {
  const SessionGate({super.key, required this.session});
  final SessionController session;
  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  @override
  void initState() {
    super.initState();
    widget.session.initialize();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      final session = widget.session;
      if (session.loading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (session.startupError != null) {
        return Scaffold(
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
      if (session.profile == null) return AuthPage(session: session);
      if (!session.profile!.onboardingCompleted) {
        return OnboardingPage(session: session);
      }
      return NavigationShell(session: session);
    },
  );
}
