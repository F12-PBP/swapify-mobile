import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/features/catalog/screens/catalog_page.dart';
import 'package:swapify_mobile/features/catalog/screens/clothing_form_page.dart';

import 'fake_swap_api.dart';

void main() {
  /// Opens the public catalog, then the sheet for the one piece in it.
  Future<void> open(WidgetTester tester, FakeSwapApi api) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api.otherPieces.add(pieceJson('Denim jacket', owner: 'nadia'));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: CatalogPage(api: api.client, initialPublicView: true),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Denim jacket'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Denim jacket'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Denim jacket'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Propose a swap'));
    await tester.tap(find.text('Propose a swap'));
    await tester.pumpAndSettle();
  }

  Iterable<String> posts(FakeSwapApi api) =>
      api.requests.where((r) => r.method == 'POST').map((r) => r.body);

  testWidgets('offers a piece from the catalog', (tester) async {
    final api = FakeSwapApi([])
      ..myPieces.addAll([
        pieceJson('Linen Shirt'),
        pieceJson('Knit Cardigan', methods: ['delivery']),
      ]);
    await open(tester, api);
    expect(find.text('1 piece'), findsOneWidget);
    expect(find.text('Knit Cardigan'), findsNothing);
    expect(find.textContaining('Not shown: 1 of your pieces'), findsOneWidget);

    // Nothing can be sent before a piece is chosen.
    await tester.tap(find.text('Send Swap Request'));
    expect(posts(api), isEmpty);

    await tester.tap(find.text('Linen Shirt'));
    await tester.enterText(find.byType(TextField), ' Hi Nadia! ');
    await tester.pump();
    await tester.tap(find.text('Send Swap Request'));
    await tester.pumpAndSettle();
    expect(jsonDecode(posts(api).single), {
      'requested_clothing': 'uuid-Denim jacket',
      'offered_clothing': 'uuid-Linen Shirt',
      'message': 'Hi Nadia!',
    });
    expect(find.textContaining('Swap request sent.'), findsOneWidget);
    expect(find.text('Send Swap Request'), findsNothing);
  });

  testWidgets('keeps the form open when the server refuses', (tester) async {
    final api = FakeSwapApi([])
      ..myPieces.add(pieceJson('Linen Shirt'))
      ..refusal = 'You already have a pending request for this piece.';
    await open(tester, api);
    await tester.tap(find.text('Linen Shirt'));
    await tester.enterText(find.byType(TextField), 'Hi!');
    await tester.pump();
    await tester.tap(find.text('Send Swap Request'));
    await tester.pumpAndSettle();
    expect(find.text(api.refusal!), findsOneWidget);
    expect(find.text('Hi!'), findsOneWidget);
  });

  testWidgets('without pieces, leads to listing one', (tester) async {
    await open(tester, FakeSwapApi([]));
    expect(find.textContaining('List one to offer it.'), findsOneWidget);
    await tester.tap(find.text('List new'));
    await tester.pumpAndSettle();
    expect(find.byType(ClothingFormPage), findsOneWidget);
  });
}
