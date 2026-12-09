import 'package:flutter/material.dart';

import 'core/api/api_client.dart';
import 'core/motion/app_motion.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/mobile_frame.dart';
import 'features/auth/session_controller.dart';
import 'features/auth/session_gate.dart';

void main() => runApp(SwapifyApp());

class SwapifyApp extends StatefulWidget {
  const SwapifyApp({super.key});
  @override
  State<SwapifyApp> createState() => _SwapifyAppState();
}

class _SwapifyAppState extends State<SwapifyApp> {
  late final session = SessionController(ApiClient());
  @override
  void dispose() {
    session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MotionSettings(
    child: MaterialApp(
      title: 'Swapify',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: (context, child) =>
          MobileFrame(child: child ?? const SizedBox.shrink()),
      home: SessionGate(session: session),
    ),
  );
}
