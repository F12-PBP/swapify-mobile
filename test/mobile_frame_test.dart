import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swapify_mobile/core/widgets/mobile_frame.dart';

void main() {
  testWidgets('constrains desktop routes and dialogs to the mobile frame', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MobileFrame(isWeb: true, child: child!),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              key: const Key('open'),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) =>
                    const AlertDialog(content: Text('Dialog')),
              ),
              child: Text('${MediaQuery.sizeOf(context).width}'),
            ),
          ),
        ),
      ),
    );

    expect(find.text('390.0'), findsOneWidget);
    final clip = tester.widget<ClipRRect>(find.byType(ClipRRect).first);
    expect(clip.borderRadius, BorderRadius.circular(26));
    expect(
      tester.getRect(find.byType(Scaffold)),
      const Rect.fromLTWH(405, 14, 390, 772),
    );
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    final dialog = tester.getRect(find.byType(AlertDialog));
    expect(dialog.left, greaterThanOrEqualTo(405));
    expect(dialog.right, lessThanOrEqualTo(795));
  });

  testWidgets('uses the full viewport on a phone', (tester) async {
    tester.view.physicalSize = const Size(430, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MobileFrame(isWeb: true, child: child!),
        home: const Scaffold(body: Text('Phone')),
      ),
    );

    expect(tester.getSize(find.byType(Scaffold)), const Size(430, 800));
  });

  testWidgets('centers the reference height on a tall web viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MobileFrame(isWeb: true, child: child!),
        home: const Scaffold(body: Text('Web')),
      ),
    );

    expect(
      tester.getRect(find.byType(Scaffold)),
      const Rect.fromLTWH(405, 78, 390, 844),
    );
  });

  testWidgets('does not constrain native desktop', (tester) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MobileFrame(isWeb: false, child: child!),
        home: const Scaffold(body: Text('Native')),
      ),
    );

    expect(tester.getSize(find.byType(Scaffold)), const Size(1200, 1000));
  });
}
