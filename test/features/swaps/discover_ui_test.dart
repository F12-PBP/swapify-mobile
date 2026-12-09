import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/features/catalog/screens/catalog_page.dart';

import 'fake_swap_api.dart';

void main() {
  testWidgets('carousel advances and sort updates the request', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeSwapApi([]);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: CatalogPage(api: api.client, initialPublicView: true),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your next favourite.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Make room for'), findsOneWidget);
    await tester.ensureVisible(find.text('Recommended'));
    await tester.tap(find.text('Recommended'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Newest').last);
    await tester.pumpAndSettle();
    expect(
      api.requests.any(
        (request) => request.url.queryParameters['sort'] == 'newest',
      ),
      isTrue,
    );
  });

  testWidgets('search hides the banner and categories until cleared', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeSwapApi([]);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: CatalogPage(api: api.client, initialPublicView: true),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'jacket');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Your next favourite.'), findsNothing);
    expect(find.byTooltip('Filter finds'), findsNothing);
    expect(
      api.requests.any(
        (request) => request.url.queryParameters['search'] == 'jacket',
      ),
      isTrue,
    );
    await tester.enterText(find.byType(TextField), '');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Filter finds'), findsOneWidget);
  });
}
