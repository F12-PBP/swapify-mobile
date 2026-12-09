import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swapify_mobile/core/widgets/swapy/swapy_motion.dart';
import 'package:swapify_mobile/core/widgets/swapy/swapy_poses.dart';

void main() {
  const mascot = ValueKey('mascot');
  Widget app({bool reduced = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: const Center(
        child: SwapyMotion(
          pose: SwapyPoses.signIn,
          width: 110,
          height: 126,
          mascotKey: mascot,
        ),
      ),
    ),
  );

  testWidgets('Swapy floats continuously with short rests', (tester) async {
    await tester.pumpWidget(app());
    await tester.pump();
    final start = tester.getTopLeft(find.byKey(mascot)).dy;
    await tester.pump(const Duration(milliseconds: 1400));
    expect(tester.getTopLeft(find.byKey(mascot)).dy, lessThan(start));

    // Each loop ends with a rest, so the screen can settle…
    await tester.pumpAndSettle();
    // …and then the next loop starts by itself.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 1400));
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('reduced motion keeps Swapy still', (tester) async {
    await tester.pumpWidget(app(reduced: true));
    await tester.pump();
    final still = tester.getTopLeft(find.byKey(mascot)).dy;
    await tester.pump(const Duration(milliseconds: 1400));
    expect(tester.getTopLeft(find.byKey(mascot)).dy, still);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
