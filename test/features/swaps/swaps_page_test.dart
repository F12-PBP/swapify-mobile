import 'package:flutter/material.dart';

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/features/chat/screens/chat_room_page.dart';
import 'package:swapify_mobile/features/swaps/screens/swaps_page.dart';
import 'package:swapify_mobile/features/swaps/widgets/swap_bits.dart';
import 'package:swapify_mobile/features/swaps/widgets/swap_card.dart';
import 'package:swapify_mobile/features/transactions/screens/transaction_detail.dart';

import 'fake_swap_api.dart';

void main() {
  Future<void> open(WidgetTester tester, FakeSwapApi api) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: SwapsPage(api: api.client)),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder badge(String label) => find.descendant(
    of: find.byType(SwapStatusBadge),
    matching: find.text(label),
  );

  testWidgets('switches between received and sent requests', (tester) async {
    await open(
      tester,
      FakeSwapApi([
        swapJson(),
        swapJson(id: 2, role: 'sent', partner: 'aya', theirs: 'Denim jacket'),
        swapJson(id: 3, role: 'sent', status: 'rejected', theirs: 'Wool scarf'),
      ]),
    );
    expect(find.text('Cream knit poncho'), findsOneWidget);
    expect(
      find.text('rizqymuh wants to swap it with your Linen Shirt'),
      findsOneWidget,
    );
    expect(find.text('Waiting for your answer.'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.text('Sent'));
    await tester.pumpAndSettle();
    expect(find.text('Cream knit poncho'), findsNothing);
    expect(
      find.text('You asked aya to swap it with your Linen Shirt'),
      findsOneWidget,
    );
    expect(find.text('This swap didn’t work out this time.'), findsOneWidget);
  });

  testWidgets('filters by status and searches on the server', (tester) async {
    final api = FakeSwapApi([
      swapJson(),
      swapJson(id: 2, status: 'rejected', theirs: 'Wool scarf'),
    ]);
    await open(tester, api);
    await tester.tap(find.widgetWithText(InkWell, 'Accepted'));
    await tester.pumpAndSettle();
    expect(
      api.lists.any((r) => r.url.queryParameters['status'] == 'accepted'),
      isTrue,
    );
    expect(find.text('No matching swaps'), findsOneWidget);
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.byType(SwapCard), findsNWidgets(2));

    await tester.tap(find.byTooltip('Search swaps'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'wool');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byType(SwapCard), findsOneWidget);
    expect(find.text('Wool scarf'), findsOneWidget);
    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    expect(find.byType(SwapCard), findsNWidgets(2));
  });

  testWidgets('loads further pages while scrolling', (tester) async {
    await open(
      tester,
      FakeSwapApi([
        for (var id = 1; id <= 11; id++) swapJson(id: id, theirs: 'Piece #$id'),
      ]),
    );
    await tester.scrollUntilVisible(
      find.text('Piece #11'),
      400,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Piece #11'), findsOneWidget);
  });

  testWidgets('shows a loading error and recovers', (tester) async {
    final api = FakeSwapApi([swapJson()])..failure = (500, 'Server is down.');
    await open(tester, api);
    expect(find.text('Server is down.'), findsOneWidget);
    api.failure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(SwapCard), findsOneWidget);
  });

  testWidgets('accepting turns the sheet into an accepted swap', (
    tester,
  ) async {
    final api = FakeSwapApi([swapJson(message: 'Sini tuker')]);
    await open(tester, api);
    await tester.tap(find.byType(SwapCard));
    await tester.pumpAndSettle();
    expect(
      find.text('Requested by rizqymuh · 27 Oct 2026, 18.20'),
      findsOneWidget,
    );
    expect(find.text('Sini tuker'), findsOneWidget);
    expect(find.text('Open Chat'), findsNothing);

    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(api.requests.where((r) => r.method == 'POST'), isEmpty);
    await tester.tap(find.text('Accept swap'));
    await tester.pumpAndSettle();
    final post = api.requests.singleWhere((r) => r.method == 'POST');
    expect(post.url.path, '/api/v1/swap-requests/1/accept/');
    // On the sheet and on the card behind it.
    expect(badge('Accepted'), findsNWidgets(2));
    expect(find.text('Reject'), findsNothing);

    await tester.tap(find.text('View transaction'));

    await tester.pumpAndSettle();
    expect(find.byType(TransactionDetailScreen), findsOneWidget);
    expect(find.text('Swap Detail'), findsNothing);
  });

  testWidgets('a refused cancellation explains itself', (tester) async {
    final api = FakeSwapApi([swapJson(role: 'sent')])
      ..conflict = 'This swap request was already cancelled.';
    await open(tester, api);
    await tester.tap(find.text('Sent'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwapCard));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel request'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes, cancel it'));
    await tester.pumpAndSettle();
    expect(
      find.text('This swap request was already cancelled.'),
      findsOneWidget,
    );
    expect(badge('Cancelled'), findsNWidgets(2));
    expect(find.text('Cancel request'), findsNothing);
  });

  testWidgets('opens the chat that belongs to the swap', (tester) async {
    final api = FakeSwapApi([
      swapJson(status: 'accepted', transaction: 'tx', chatRoom: 7),
    ]);
    api.chatRooms.add({
      'id': 7,
      'swap_request': 1,
      'partner_username': 'rizqymuh',
      'is_active': true,
    });
    await open(tester, api);
    await tester.tap(find.byType(SwapCard));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Chat'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final page = tester.widget<ChatRoomPage>(find.byType(ChatRoomPage));
    expect(page.room.id, 7);
    // Stops the chat's polling timer.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a completed swap submits a review and refreshes its state', (
    tester,
  ) async {
    final api = FakeSwapApi([
      swapJson(status: 'accepted', transaction: 'tx', pieceStatus: 'swapped'),
    ]);
    await open(tester, api);
    await tester.tap(find.text('Rate & Review'));
    await tester.pumpAndSettle();
    expect(find.text('How was your swap?'), findsOneWidget);
    await tester.tap(find.byTooltip('5 stars'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Friendly'));
    await tester.enterText(find.byType(TextField).last, 'Lovely exchange');
    await tester.ensureVisible(find.text('Share my review'));
    await tester.tap(find.text('Share my review'));
    await tester.pumpAndSettle();
    final request = api.requests.singleWhere(
      (r) => r.method == 'POST' && r.url.path.endsWith('/reviews/'),
    );
    expect(jsonDecode(request.body), {
      'rating': 5,
      'comment': 'Friendly\nLovely exchange',
    });
    expect(find.text('Thanks for the kind words!'), findsOneWidget);
    await tester.tap(find.text('Back to My Swaps'));
    await tester.pumpAndSettle();
    expect(find.text('Rate & Review'), findsNothing);
  });

  testWidgets('a refused review keeps the form and entered comment', (
    tester,
  ) async {
    final api = FakeSwapApi([
      swapJson(status: 'accepted', transaction: 'tx', pieceStatus: 'swapped'),
    ]);
    await open(tester, api);
    await tester.tap(find.text('Rate & Review'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('4 stars'));
    await tester.enterText(find.byType(TextField).last, 'My review');
    api.refusal = 'You have already reviewed this transaction.';
    await tester.ensureVisible(find.text('Share my review'));
    await tester.tap(find.text('Share my review'));
    await tester.pumpAndSettle();
    expect(
      find.text('You have already reviewed this transaction.'),
      findsOneWidget,
    );
    expect(find.text('My review'), findsOneWidget);
    expect(find.text('Thanks for the kind words!'), findsNothing);
  });
}
