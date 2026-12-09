import '/core/api/api_client.dart';

int _intValue(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

int? _nullableIntValue(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

DateTime? _dateValue(Object? value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}

Map<String, dynamic> _jsonMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  throw const FormatException('Format data chat tidak valid.');
}

class ChatRoom {
  const ChatRoom({
    required this.id,
    required this.swapRequestId,
    required this.partnerUsername,
    required this.partnerName,
    required this.isActive,
    required this.unreadCount,
    this.lastMessage,
    this.lastMessageAt,
  });

  final int id;
  final int swapRequestId;
  final String partnerUsername;
  final String partnerName;
  final bool isActive;
  final int unreadCount;
  final String? lastMessage;
  final DateTime? lastMessageAt;

  factory ChatRoom.fromJson(Map<String, dynamic> json) {
    final username = (json['partner_username'] ?? '').toString();

    return ChatRoom(
      id: _intValue(json['id']),
      swapRequestId: _intValue(json['swap_request']),
      partnerUsername: username,
      partnerName: (json['partner_display_name'] ?? username).toString(),
      isActive: json['is_active'] == true,
      unreadCount: _intValue(json['unread_count']),
      lastMessage: json['last_message']?.toString(),
      lastMessageAt: _dateValue(
        json['last_message_at'] ??
            json['last_message_time'] ??
            json['updated_at'],
      ),
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.roomId,
    required this.senderUsername,
    required this.text,
    required this.sentAt,
    required this.isRead,
    required this.isMine,
  });

  final int id;
  final int roomId;
  final String senderUsername;
  final String text;
  final DateTime sentAt;
  final bool isRead;
  final bool isMine;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: _intValue(json['id']),
      roomId: _intValue(json['chat_room']),
      senderUsername: (json['sender_username'] ?? '').toString(),
      text: (json['message'] ?? '').toString(),
      sentAt: DateTime.parse(json['sent_at'].toString()),
      isRead: json['is_read'] == true,
      isMine: json['is_mine'] == true,
    );
  }
}

class ChatMessagePage {
  const ChatMessagePage({
    required this.isActive,
    required this.messages,
    required this.hasMore,
    this.nextBefore,
  });

  final bool isActive;
  final List<ChatMessage> messages;
  final bool hasMore;
  final int? nextBefore;

  factory ChatMessagePage.fromJson(Map<String, dynamic> json) {
    final rawMessages = json['messages'];
    final messages = rawMessages is List ? rawMessages : const <dynamic>[];

    return ChatMessagePage(
      isActive: json['is_active'] == true,
      messages: messages
          .map((item) => ChatMessage.fromJson(_jsonMap(item)))
          .toList(growable: false),
      hasMore: json['has_more'] == true,
      nextBefore: _nullableIntValue(json['next_before']),
    );
  }
}

class ChatRepository {
  ChatRepository(this.api);

  final ApiClient api;

  Future<List<ChatRoom>> loadRooms() async {
    final rows = await api.requestList('chat/rooms/');
    return rows
        .map((row) => ChatRoom.fromJson(_jsonMap(row)))
        .toList(growable: false);
  }

  Future<ChatMessagePage> loadLatestMessages(int roomId) async {
    final json = await api.request('GET', _messagesPath(roomId));
    return ChatMessagePage.fromJson(json);
  }

  Future<ChatMessagePage> loadNewMessages(
    int roomId, {
    required int after,
  }) async {
    final json = await api.request('GET', _messagesPath(roomId, after: after));
    return ChatMessagePage.fromJson(json);
  }

  Future<ChatMessagePage> loadOlderMessages(
    int roomId, {
    required int before,
  }) async {
    final json = await api.request(
      'GET',
      _messagesPath(roomId, before: before),
    );
    return ChatMessagePage.fromJson(json);
  }

  Future<ChatMessage> sendMessage(int roomId, String text) async {
    final json = await api.request(
      'POST',
      'chat/rooms/$roomId/messages/',
      data: {'message': text},
    );
    return ChatMessage.fromJson(json);
  }

  Future<void> markRead(int roomId) async {
    await api.request('POST', 'chat/rooms/$roomId/read/');
  }

  String _messagesPath(int roomId, {int? after, int? before}) {
    final query = <String, String>{'limit': '30'};

    if (after != null) query['after'] = '$after';
    if (before != null) query['before'] = '$before';

    return 'chat/rooms/$roomId/messages/?'
        '${Uri(queryParameters: query).query}';
  }
}
