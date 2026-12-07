import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransition;
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swapify_mobile/core/motion/app_motion.dart';

void main() {
  testWidgets('press feedback responds and keeps the button functional', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: PressFeedback(
              enabled: true,
              child: TextButton(
                onPressed: () => taps++,
                child: const Text('Continue'),
              ),
            ),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Continue')),
    );
    await tester.pump();
    await tester.pump(AppMotion.quick);
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, .98);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
  });

  testWidgets(
    'respects Android disable animations and iOS reduce motion changes',
    (tester) async {
      final dispatcher = tester.binding.platformDispatcher;
      addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
      await tester.pumpWidget(
        MotionSettings(
          child: MaterialApp(
            home: Builder(
              builder: (context) => Text(
                AppMotion.duration(
                  context,
                  AppMotion.transition,
                ).inMilliseconds.toString(),
              ),
            ),
          ),
        ),
      );
      expect(find.text('220'), findsOneWidget);
      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(reduceMotion: true);
      await tester.pump();
      expect(find.text('0'), findsOneWidget);
      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pump();
      expect(find.text('0'), findsOneWidget);
      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      await tester.pump();
      expect(find.text('220'), findsOneWidget);
    },
  );
  testWidgets(
    'reduced motion keeps iOS route in its final position and can go back',
    (tester) async {
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
      await tester.pumpWidget(
        MotionSettings(
          child: MaterialApp(
            theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const Scaffold(
                          body: Center(child: Text('Details')),
                        ),
                      ),
                    ),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      expect(find.text('Details'), findsOneWidget);
      final transition = tester.widget<CupertinoPageTransition>(
        find
            .ancestor(
              of: find.text('Details'),
              matching: find.byType(CupertinoPageTransition),
            )
            .first,
      );
      expect(transition.primaryRouteAnimation.value, 1);
      await tester.pumpAndSettle();
      await tester.timedDragFrom(
        const Offset(1, 300),
        const Offset(300, 0),
        const Duration(milliseconds: 200),
      );
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
    },
  );
}
