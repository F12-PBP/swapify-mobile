import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/features/swaps/models/swap_request.dart';

/// One page of swap requests. [count] is the total across all pages.
typedef SwapPage = ({List<SwapRequest> swaps, int count, bool hasMore});

class SwapRepository {
  const SwapRepository(this.api);

  final ApiClient api;

  Future<SwapPage> list({
    required SwapRole role,
    SwapStatus? status,
    String search = '',
    int page = 1,
  }) async {
    final query = Uri(
      queryParameters: {
        'role': role.name,
        'page': '$page',
        if (status != null) 'status': status.name,
        if (search.isNotEmpty) 'search': search,
      },
    ).query;
    final body = await api.request('GET', 'swap-requests/?$query');
    return (
      swaps: [for (final row in body['results'] as List) _parse(row)],
      count: body['count'] as int,
      hasMore: body['next'] != null,
    );
  }

  Future<SwapRequest> fetch(int id) async =>
      _parse(await api.request('GET', 'swap-requests/$id/'));

  Future<SwapRequest> act(int id, SwapAction action) async {
    final body = await api.request('POST', 'swap-requests/$id/${action.name}/');
    return _parse(body['swap_request']);
  }

  /// Every piece the signed-in person could offer right now.
  Future<List<SwapPiece>> myAvailablePieces() async {
    final pieces = <SwapPiece>[];
    for (var page = 1; ; page++) {
      final body = await api.request(
        'GET',
        'clothing/me/?status=available&page=$page',
      );
      for (final row in body['results'] as List) {
        pieces.add(SwapPiece.fromJson(Map<String, dynamic>.from(row as Map)));
      }
      if (body['next'] == null) return pieces;
    }
  }

  Future<SwapRequest> create({
    required SwapPiece requested,
    required SwapPiece offered,
    required String message,
  }) async => _parse(
    await api.request(
      'POST',
      'swap-requests/',
      data: {
        'requested_clothing': requested.uuid,
        'offered_clothing': offered.uuid,
        'message': message,
      },
    ),
  );

  Future<void> review(String transactionId, int rating, String comment) =>
      api.request(
        'POST',
        'transactions/$transactionId/reviews/',
        data: {'rating': rating, 'comment': comment},
      );

  SwapRequest _parse(Object? json) =>
      SwapRequest.fromJson(Map<String, dynamic>.from(json as Map));
}
