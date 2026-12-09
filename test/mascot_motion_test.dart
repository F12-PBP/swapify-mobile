import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swapify_mobile/core/widgets/swapy/mascot_motion.dart';

void main() {
  const mascot = SizedBox(key: Key('mascot'), width: 80, height: 80);

  Widget app(Widget child, {bool reduced = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Scaffold(body: Center(child: child)),
    ),
  );

  Offset position(WidgetTester tester) =>
      tester.getTopLeft(find.byKey(const Key('mascot')));

  group('MascotMotion', () {
    for (final style in MascotMotionStyle.values) {
      testWidgets('$style moves, then rests so the screen can settle', (
        tester,
      ) async {
        await tester.pumpWidget(
          app(MascotMotion(style: style, child: mascot)),
        );
        final start = position(tester);
        var moved = false;
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          if (position(tester) != start) moved = true;
        }
        expect(moved, isTrue);

        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('reduced motion keeps the mascot still', (tester) async {
      await tester.pumpWidget(
        app(
          const MascotMotion(style: MascotMotionStyle.hop, child: mascot),
          reduced: true,
        ),
      );
      final start = position(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.hasRunningAnimations, isFalse);
      expect(position(tester), start);
    });

    testWidgets('delay holds the first loop back', (tester) async {
      await tester.pumpWidget(
        app(
          const MascotMotion(
            style: MascotMotionStyle.hop,
            delay: Duration(milliseconds: 600),
            child: mascot,
          ),
        ),
      );
      final start = position(tester);
      await tester.pump(const Duration(milliseconds: 300));
      expect(position(tester), start);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 300));
      expect(position(tester), isNot(start));
      // Leave the loop mid-way: removing the widget must cancel its timers.
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('MascotCelebration', () {
    testWidgets('pops the mascot in, bursts, then carries on idling', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(const MascotCelebration(hearts: true, child: mascot)),
      );
      expect(
        tester.getSize(find.byType(MascotCelebration)),
        const Size(300, 300),
      );
      // Starts hidden and small, then grows into place.
      final opacity = find.descendant(
        of: find.byType(MascotCelebration),
        matching: find.byType(Opacity),
      );
      expect(tester.widget<Opacity>(opacity).opacity, 0);
      // Transforms move the painted corners, not the layout size.
      double shownWidth() {
        final mascot = find.byKey(const Key('mascot'));
        return tester.getBottomRight(mascot).dx - tester.getTopLeft(mascot).dx;
      }

      final small = shownWidth();
      await tester.pump(const Duration(milliseconds: 450));
      expect(tester.widget<Opacity>(opacity).opacity, 1);
      expect(shownWidth(), greaterThan(small));

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('mascot')), findsOneWidget);
    });

    testWidgets('reduced motion shows only the mascot', (tester) async {
      await tester.pumpWidget(
        app(const MascotCelebration(child: mascot), reduced: true),
      );
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.byKey(const Key('mascot')), findsOneWidget);
    });
  });
}
