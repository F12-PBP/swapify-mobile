import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swapify_mobile/core/widgets/swapy/swapy_celebration.dart';

void main() {
  Widget app({bool reduced = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: const Scaffold(body: Center(child: SwapyCelebration())),
    ),
  );

  testWidgets('Swapy celebrates, then settles so the screen can rest', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.hasRunningAnimations, isTrue);
    final size = tester.getSize(find.byType(SwapyCelebration));
    expect(size.width, 272);
    expect(size.height, closeTo(299.2, .01));

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // A tap while idle plays a hop and a mini confetti burst.
    await tester.tap(find.byType(SwapyCelebration));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('reduced motion shows the resting pose without animating', (
    tester,
  ) async {
    await tester.pumpWidget(app(reduced: true));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);

    await tester.tap(find.byType(SwapyCelebration));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
