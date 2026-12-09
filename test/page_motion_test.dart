import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swapify_mobile/core/motion/page_motion.dart';

Widget _page(String name) => Column(
  key: ValueKey(name),
  children: [
    PageFade(child: Text('$name header')),
    Expanded(
      child: PageSheet(child: SizedBox.expand(child: Text('$name sheet'))),
    ),
  ],
);

Widget _switcher(String name) => MaterialApp(
  home: AnimatedSwitcher(
    duration: const Duration(milliseconds: 560),
    transitionBuilder: PageMotion.transition,
    child: _page(name),
  ),
);

void main() {
  testWidgets('sheet rises like a drawer and the old one sinks', (
    tester,
  ) async {
    await tester.pumpWidget(_switcher('one'));
    final resting = tester.getTopLeft(find.text('one sheet')).dy;

    await tester.pumpWidget(_switcher('two'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.getTopLeft(find.text('two sheet')).dy, greaterThan(resting));
    expect(tester.getTopLeft(find.text('one sheet')).dy, greaterThan(resting));

    await tester.pumpAndSettle();
    expect(find.text('one sheet'), findsNothing);
    expect(tester.getTopLeft(find.text('two sheet')).dy, resting);
  });

  testWidgets('outside a switcher nothing moves', (tester) async {
    await tester.pumpWidget(MaterialApp(home: _page('solo')));
    final start = tester.getTopLeft(find.text('solo sheet')).dy;
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getTopLeft(find.text('solo sheet')).dy, start);
  });
}
