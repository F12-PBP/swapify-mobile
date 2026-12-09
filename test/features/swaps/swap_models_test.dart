import 'package:flutter_test/flutter_test.dart';
import 'package:swapify_mobile/features/swaps/models/swap_dates.dart';
import 'package:swapify_mobile/features/swaps/models/swap_request.dart';

import 'fake_swap_api.dart';

void main() {
  test('pieces follow the side the person is on', () {
    final received = SwapRequest.fromJson(swapJson());
    expect(received.partner, 'rizqymuh');
    expect(received.theirPiece, same(received.offered));
    expect(received.myPiece.name, 'Linen Shirt');
    expect(received.actions, {SwapAction.accept, SwapAction.reject});

    final sent = SwapRequest.fromJson(swapJson(role: 'sent'));
    expect(sent.partner, 'rizqymuh');
    expect(sent.theirPiece, same(sent.requested));
    expect(sent.actions, {SwapAction.cancel});
  });

  test('only a completed, unreviewed swap can be reviewed', () {
    SwapRequest swap(String pieces, {bool reviewed = false}) =>
        SwapRequest.fromJson({
          ...swapJson(
            status: 'accepted',
            transaction: 'tx',
            pieceStatus: pieces,
          ),
          'has_reviewed': reviewed,
        });
    expect(swap('reserved').canReview, isFalse);
    expect(swap('swapped').canReview, isTrue);
    expect(swap('swapped', reviewed: true).canReview, isFalse);
  });

  test('dates are shown in WIB', () {
    final now = DateTime.utc(2026, 10, 27, 18); // 28 Oct, 01.00 WIB
    String short(DateTime time) => shortSwapDate(time, now: now);
    expect(short(DateTime.utc(2026, 10, 27, 17, 5)), 'Today, 00.05');
    expect(short(DateTime.utc(2026, 10, 27, 16, 59)), 'Yesterday');
    expect(short(DateTime.utc(2026, 10, 8)), '08 Oct');
    expect(short(DateTime.utc(2025, 10, 8)), '08 Oct 2025');
    expect(
      fullSwapDate(DateTime.utc(2026, 10, 27, 11, 20)),
      '27 Oct 2026, 18.20',
    );
  });
}
