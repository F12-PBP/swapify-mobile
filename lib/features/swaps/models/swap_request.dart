enum SwapStatus {
  pending('Pending'),
  accepted('Accepted'),
  rejected('Rejected'),
  cancelled('Cancelled');

  const SwapStatus(this.label);

  final String label;
}

/// Which side of a swap the signed-in person is on.
enum SwapRole {
  received('Received'),
  sent('Sent');

  const SwapRole(this.label);

  final String label;
}

enum SwapAction { accept, reject, cancel }

/// A piece of clothing as the swap endpoints describe it.
class SwapPiece {
  const SwapPiece({
    required this.name,
    this.uuid = '',
    this.owner = '',
    this.imageUrl = '',
    this.type = '',
    this.size = '',
    this.condition = '',
    this.status = '',
    this.exchangeMethods = const [],
  });

  factory SwapPiece.fromJson(Map<String, dynamic> json) => SwapPiece(
    name: json['name']?.toString() ?? '',
    uuid: json['uuid']?.toString() ?? '',
    owner: json['owner']?.toString() ?? '',
    imageUrl: json['image_url']?.toString() ?? '',
    type: json['type']?.toString() ?? '',
    size: json['size']?.toString() ?? '',
    condition: json['condition']?.toString() ?? '',
    status: json['status']?.toString() ?? '',
    exchangeMethods: [
      for (final method in json['exchange_methods'] as List? ?? const [])
        '$method',
    ],
  );

  final String name;
  final String uuid;

  /// Username of the person who owns the piece.
  final String owner;
  final String imageUrl;
  final String type;
  final String size;
  final String condition;

  /// `available`, `reserved` or `swapped`.
  final String status;

  /// `meetup`, `delivery` or both. An empty list means both.
  final List<String> exchangeMethods;

  /// Whether the two pieces can change hands the same way.
  bool sharesMethodWith(SwapPiece other) =>
      exchangeMethods.isEmpty ||
      other.exchangeMethods.isEmpty ||
      exchangeMethods.any(other.exchangeMethods.contains);
}

/// One swap request, from the signed-in person's point of view.
class SwapRequest {
  const SwapRequest({
    required this.id,
    required this.status,
    required this.role,
    required this.requester,
    required this.owner,
    required this.requested,
    required this.offered,
    required this.createdAt,
    this.message = '',
    this.actions = const {},
    this.transactionId,
    this.chatRoomId,
    this.hasReviewed = false,
  });

  factory SwapRequest.fromJson(Map<String, dynamic> json) {
    final actions = json['actions'] as List? ?? const [];
    return SwapRequest(
      id: json['id'] as int,
      status: SwapStatus.values.byName(json['status'] as String),
      role: SwapRole.values.byName(json['role'] as String),
      requester: json['requester'] as String,
      owner: json['owner'] as String,
      requested: SwapPiece.fromJson(
        Map<String, dynamic>.from(json['requested_clothing'] as Map),
      ),
      offered: SwapPiece.fromJson(
        Map<String, dynamic>.from(json['offered_clothing'] as Map),
      ),
      createdAt: DateTime.parse(json['created_at'] as String),
      message: json['message'] as String? ?? '',
      actions: {
        for (final action in SwapAction.values)
          if (actions.contains(action.name)) action,
      },
      transactionId: json['transaction'] as String?,
      chatRoomId: json['chat_room'] as int?,
      hasReviewed: json['has_reviewed'] == true,
    );
  }

  final int id;
  final SwapStatus status;
  final SwapRole role;

  /// Username of the person who sent the request.
  final String requester;

  /// Username of the person who owns the requested piece.
  final String owner;
  final SwapPiece requested;
  final SwapPiece offered;
  final DateTime createdAt;
  final String message;

  /// What the server lets the signed-in person do right now.
  final Set<SwapAction> actions;
  final String? transactionId;
  final int? chatRoomId;
  final bool hasReviewed;

  bool get isReceived => role == SwapRole.received;
  String get partner => isReceived ? requester : owner;

  /// The piece the signed-in person would get, and the one they would give.
  SwapPiece get theirPiece => isReceived ? offered : requested;
  SwapPiece get myPiece => isReceived ? requested : offered;

  /// The API doesn't send the transaction status, but completing a transaction
  /// is what marks both pieces as swapped.
  bool get isCompleted =>
      status == SwapStatus.accepted &&
      requested.status == 'swapped' &&
      offered.status == 'swapped';

  bool get canReview => isCompleted && transactionId != null && !hasReviewed;

  /// One line on what happens next, or what happened.
  String get hint => switch (status) {
    SwapStatus.pending =>
      isReceived ? 'Waiting for your answer.' : 'Waiting for $owner’s answer.',
    SwapStatus.accepted =>
      isCompleted ? 'Swap completed.' : 'Plan the handover together in chat.',
    SwapStatus.rejected => 'This swap didn’t work out this time.',
    SwapStatus.cancelled => 'This request was cancelled.',
  };
}
