import 'dart:async';

import 'package:flutter/material.dart';

import '/core/api/api_client.dart';
import 'chat_repository.dart';
import 'chat_room_page.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({
    super.key,
    required this.api,
  });

  final ApiClient api;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late final ChatRepository _repository;

  List<ChatRoom> _rooms = [];
  bool _loading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _repository = ChatRepository(widget.api);
    unawaited(_loadRooms());
  }

  Future<void> _loadRooms({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final rooms = await _repository.loadRooms();
      if (!mounted) return;

      setState(() {
        _rooms = rooms;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _errorText(error));
    } finally {
      if (mounted && showLoading) {
        setState(() => _loading = false);
      }
    }
  }

  String _errorText(Object error) {
    if (error is ApiException) {
      return 'HTTP ${error.status}: ${error.message}';
    }
    return 'Tidak dapat memuat chat: $error';
  }

  List<ChatRoom> get _visibleRooms {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return _rooms;

    return _rooms.where((room) {
      final text = '${room.partnerName} ${room.lastMessage ?? ''}';
      return text.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final rooms = _visibleRooms;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat'),
        actions: [
          IconButton(
            tooltip: 'Refresh chats',
            onPressed: () => unawaited(_loadRooms()),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: 'Search conversations',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          Expanded(child: _buildRoomList(rooms)),
        ],
      ),
    );
  }

  Widget _buildRoomList(List<ChatRoom> rooms) {
    if (_loading && _rooms.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _rooms.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => unawaited(_loadRooms()),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadRooms(showLoading: false),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: rooms.isEmpty ? 1 : rooms.length,
        itemBuilder: (context, index) {
          if (rooms.isEmpty) {
            return SizedBox(
              height: 220,
              child: Center(
                child: Text(
                  _query.isEmpty
                      ? 'No conversations yet.'
                      : 'No conversations match your search.',
                ),
              ),
            );
          }

          final room = rooms[index];
          final initial = room.partnerName.trim().isEmpty
              ? '?'
              : room.partnerName.trim()[0].toUpperCase();
          final preview = room.lastMessage?.trim();

          return ListTile(
            leading: CircleAvatar(child: Text(initial)),
            title: Text(room.partnerName),
            subtitle: Text(
              preview?.isNotEmpty == true
                  ? preview!
                  : room.isActive
                      ? 'Start a conversation'
                      : 'Chat closed',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: room.unreadCount > 0
                ? CircleAvatar(
                    radius: 13,
                    child: Text(
                      room.unreadCount > 99 ? '99+' : '${room.unreadCount}',
                      style: const TextStyle(fontSize: 10),
                    ),
                  )
                : const Icon(Icons.chevron_right),
            onTap: () async {
              await Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => ChatRoomPage(
                    api: widget.api,
                    room: room,
                  ),
                ),
              );

              if (mounted) {
                await _loadRooms(showLoading: false);
              }
            },
          );
        },
      ),
    );
  }
}