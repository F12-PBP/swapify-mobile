import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/core/widgets/swapy/mascot_motion.dart';

class ClothingSuccessPage extends StatelessWidget {
  const ClothingSuccessPage({
    super.key,
    this.locationLabel,
    required this.onViewWardrobe,
    required this.onListAnother,
  });

  final String? locationLabel;
  final Future<void> Function() onViewWardrobe;
  final VoidCallback onListAnother;

  @override
  Widget build(BuildContext context) {
    final city = locationLabel?.trim();
    final location = city == null || city.isEmpty ? 'your area' : city;
    final size = MediaQuery.sizeOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: SwapifyColors.primary,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: Colors.white,
      ),
      child: Scaffold(
        backgroundColor: SwapifyColors.primary,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: size.height * .127,
              left: 0,
              right: 0,
              height: size.height * .46,
              child: Semantics(
                image: true,
                label: 'Swapify mascot celebrating a new listing',
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final side = constraints.biggest.shortestSide;
                    return Center(
                      child: MascotCelebration(
                        size: side * 1.15,
                        child: Image.asset(
                          'assets/images/onboarding/item_live_hero.png',
                          width: side * .95,
                          height: side * .95,
                          fit: BoxFit.contain,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                height: size.height * .335,
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(27)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                    child: Column(
                      children: [
                        const Text(
                          'Your piece is live!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Fraunces',
                            fontSize: 25,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            color: SwapifyColors.primary,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          'Swappers in $location can now find it. We’ll ping you when someone wants to swap.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.45,
                            color: SwapifyColors.muted,
                          ),
                        ),
                        const Spacer(),
                        SizedBox(
                          width: double.infinity,
                          height: 42,
                          child: FilledButton(
                            onPressed: () => onViewWardrobe(),
                            style: FilledButton.styleFrom(
                              backgroundColor: SwapifyColors.primary,
                              foregroundColor: Colors.white,
                              shape: const StadiumBorder(),
                            ),
                            child: const Text('View my wardrobe'),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 42,
                          child: OutlinedButton(
                            onPressed: onListAnother,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: SwapifyColors.primary,
                              side: const BorderSide(
                                color: SwapifyColors.primary,
                                width: 1.5,
                              ),
                              shape: const StadiumBorder(),
                            ),
                            child: const Text('List another piece'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
