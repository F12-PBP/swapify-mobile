import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_theme.dart';
import 'auth_widgets.dart';

class SetupCompletePage extends StatelessWidget {
  const SetupCompletePage({
    super.key,
    required this.name,
    required this.onContinue,
  });
  final String name;
  final VoidCallback onContinue;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: SwapifyColors.primaryLight,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 40,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Spacer(),
                      Center(
                        child: SizedBox(
                          width: 190.273,
                          height: 224.364,
                          child: SvgPicture.asset('${assetPath}mascot.svg'),
                        ),
                      ),
                      const SizedBox(height: 24),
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
                      const SizedBox(height: 20),
                      const Text(
                        'Your profile is ready. Discover pieces near you, or list something you no longer reach for.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: mutedText,
                          fontSize: 14,
                          height: 20 / 14,
                        ),
                      ),
                      const Spacer(),
                      DesignButton(
                        label: 'Find my next favourite',
                        onPressed: onContinue,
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
  );
}
