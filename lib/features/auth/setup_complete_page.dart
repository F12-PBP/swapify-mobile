import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/motion/page_motion.dart';
import '../../core/widgets/swapy/swapy_celebration.dart';
import 'auth_widgets.dart';

class SetupCompletePage extends StatelessWidget {
  const SetupCompletePage({
    super.key,
    required this.name,
    required this.onContinue,
    required this.onList,
  });
  final String name;
  final VoidCallback onContinue;
  final VoidCallback onList;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: PageMotion.background(context, darkRed),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Expanded(
                          child: PageFade(
                            child: Center(
                              child: MascotBackdrop(
                                complete: true,
                                child: SwapyCelebration(
                                  width: 290,
                                  showBackdrop: false,
                                  onDark: true,
                                ),
                              ),
                            ),
                          ),
                        ),
                        PageSheet(
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(20, 28, 20, 40),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(28),
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'A fresh start looks good on you, $name!',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontFamily: 'Fraunces',
                                    color: darkRed,
                                    fontSize: 30,
                                    height: 1.2,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Your profile is ready. Discover pieces near you, or list something you no longer reach for.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: mutedText,
                                    fontSize: 14,
                                    height: 20 / 14,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                DesignButton(
                                  label: 'Find my next favourite',
                                  onPressed: onContinue,
                                ),
                                const SizedBox(height: 12),
                                DesignButton(
                                  label: 'List my first piece',
                                  onPressed: onList,
                                  outline: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
