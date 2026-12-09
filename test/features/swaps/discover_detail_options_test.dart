import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swapify_mobile/features/catalog/screens/discover_detail_page.dart';

import 'fake_swap_api.dart';

void main() {
  testWidgets('marks only the exchange methods offered by the owner', (
    tester,
  ) async {
    final item = pieceJson('Coat', owner: 'nadia', methods: ['meetup']);
    await tester.pumpWidget(
      MaterialApp(
        home: DiscoverDetailPage(api: FakeSwapApi([]).client, item: item),
      ),
    );
    await tester.scrollUntilVisible(
      find.text('Available options'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_unchecked), findsOneWidget);
    expect(find.text('Not offered for this piece.'), findsOneWidget);
  });
}
