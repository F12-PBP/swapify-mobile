import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:swapify_mobile/core/api/api_client.dart';

/// An in-memory stand-in for the swap endpoints, answering like the backend.
class FakeSwapApi {
  FakeSwapApi(this.swaps);

  final List<Map<String, dynamic>> swaps;
  final List<http.Request> requests = [];
  final List<Map<String, dynamic>> chatRooms = [];

  /// The signed-in person's available pieces, and everyone else's.
  final List<Map<String, dynamic>> myPieces = [];
  final List<Map<String, dynamic>> otherPieces = [];

  /// When set, new requests are refused with this reason.
  String? refusal;

  final Map<String, Map<String, dynamic>> transactions = {};

  /// When set, every request is answered with this error.
  (int, String)? failure;

  /// When set, accept, reject and cancel are answered with this conflict.
  String? conflict;

  late final client = ApiClient(client: MockClient(_answer));

  Iterable<http.Request> get lists => requests.where(
    (r) => r.method == 'GET' && r.url.path.endsWith('/swap-requests/'),
  );

  Future<http.Response> _answer(http.Request request) async {
    requests.add(request);
    if (failure case (final status, final detail)) {
      return _json({'detail': detail}, status);
    }
    final path = request.url.path.replaceFirst('/api/v1/', '');
    final parts = path.split('/').where((part) => part.isNotEmpty).toList();
    if (path == 'auth/csrf/') return _json({});
    if (parts.first == 'transactions' && parts.last == 'reviews') {
      if (refusal != null) return _json({'detail': refusal}, 400);
      swaps.firstWhere(
        (swap) => swap['transaction'] == parts[1],
      )['has_reviewed'] = true;
      return _json({'detail': 'Review created.'}, 201);
    }
    if (path == '/chat/rooms/') return _json(chatRooms);
    if (parts.first == 'clothing') {
      final pieces = parts.contains('me') ? myPieces : otherPieces;
      return _json({'count': pieces.length, 'next': null, 'results': pieces});
    }
    if (parts.first == 'transaction') {
      final id = parts[1];
      return _json(
        transactions[id] ??
            {
              'id': id,
              'swap_request': '1',
              'requester': 'rizqymuh',
              'owner': 'me',
              'method': 'Meetup',
              'status': 'Waiting',
              'requester_started': false,
              'owner_started': false,
            },
      );
    }
    if (request.method == 'POST' && parts.length == 1) {
      if (refusal != null) return _json({'detail': refusal!}, 400);
      final swap = swapJson(role: 'sent');
      swaps.add(swap);
      return _json(swap, 201);
    }
    if (parts.length == 1) return _list(request.url.queryParameters);

    final swap = swaps.firstWhere((s) => '${s['id']}' == parts[1]);
    if (parts.length == 2) return _json(swap);
    if (conflict != null) {
      swap['status'] = 'cancelled';
      swap['actions'] = <String>[];
      return _json({'detail': conflict}, 409);
    }
    swap['status'] = switch (parts[2]) {
      'accept' => 'accepted',
      'reject' => 'rejected',
      _ => 'cancelled',
    };
    swap['actions'] = <String>[];
    if (parts[2] == 'accept') {
      swap['transaction'] = 'tx-${swap['id']}';
      swap['chat_room'] = 7;
    }
    return _json({'detail': 'Done.', 'swap_request': swap});
  }

  http.Response _list(Map<String, String> query) {
    const pageSize = 8;
    final search = query['search']?.toLowerCase() ?? '';
    final matches = [
      for (final swap in swaps)
        if (swap['role'] == query['role'] &&
            (query['status'] == null || swap['status'] == query['status']) &&
            jsonEncode(swap).toLowerCase().contains(search))
          swap,
    ];
    final page = int.parse(query['page'] ?? '1');
    return _json({
      'count': matches.length,
      'next': matches.length > page * pageSize ? 'next' : null,
      'previous': null,
      'results': matches.skip((page - 1) * pageSize).take(pageSize).toList(),
    });
  }

  http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json'},
  );
}

Map<String, dynamic> pieceJson(
  String name, {
  String owner = 'me',
  List<String> methods = const ['meetup'],
}) => {
  'uuid': 'uuid-$name',
  'owner': owner,
  'name': name,
  'image_url': '',
  'type': 'top',
  'size': 'M',
  'condition': 'good',
  'status': 'available',
  'exchange_methods': methods,
};

Map<String, dynamic> swapJson({
  int id = 1,
  String status = 'pending',
  String role = 'received',
  String partner = 'rizqymuh',
  String theirs = 'Cream knit poncho',
  String mine = 'Linen Shirt',
  String pieceStatus = 'available',
  String message = '',
  String? transaction,
  int? chatRoom,
  String createdAt = '2026-10-27T11:20:00Z',
  String imageUrl = '',
}) {
  final received = role == 'received';
  Map<String, dynamic> piece(String name, String owner) => {
    'uuid': 'uuid-$name',
    'owner': owner,
    'name': name,
    'image_url': imageUrl,
    'type': 'top',
    'size': 'M',
    'condition': 'like_new',
    'status': pieceStatus,
    'exchange_methods': ['meetup'],
  };
  return {
    'id': id,
    'status': status,
    'message': message,
    'requester': received ? partner : 'me',
    'owner': received ? 'me' : partner,
    'role': role,
    'requested_clothing': received ? piece(mine, 'me') : piece(theirs, partner),
    'offered_clothing': received ? piece(theirs, partner) : piece(mine, 'me'),
    'actions': status != 'pending'
        ? <String>[]
        : received
        ? ['accept', 'reject']
        : ['cancel'],
    'transaction': transaction,
    'chat_room': chatRoom,
    'has_reviewed': false,
    'created_at': createdAt,
    'updated_at': createdAt,
  };
}
