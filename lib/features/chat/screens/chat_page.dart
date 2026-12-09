import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:swapify_mobile/core/widgets/swapy/mascot_motion.dart';

import '/core/api/api_client.dart';
import 'chat_repository.dart';
import 'chat_room_page.dart';
import '/core/theme/app_theme.dart';
import '/features/swaps/data/swap_repository.dart';
import '/features/swaps/models/swap_request.dart';
import '/features/chat/widgets/chat_header.dart';
import '/features/chat/widgets/chat_time.dart';
import '/features/chat/widgets/chat_ui.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.api, this.onDiscover});

  final ApiClient api;
  final VoidCallback? onDiscover;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late final ChatRepository _repository;
  late final SwapRepository _swapRepository;

  final Map<int, Future<SwapRequest?>> _swapRequests = {};
  List<ChatRoom> _rooms = [];
  bool _loading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _repository = ChatRepository(widget.api);
    _swapRepository = SwapRepository(widget.api);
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
        _swapRequests.clear();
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

  Future<SwapRequest?> _swapRequestFor(int id) =>
      _swapRequests.putIfAbsent(id, () async {
        try {
          return await _swapRepository.fetch(id);
        } catch (_) {
          return null;
        }
      });

  String _errorText(Object error) {
    if (error is ApiException) {
      return 'HTTP ${error.status}: ${error.message}';
    }
    return 'Tidak dapat memuat chat: $error';
  }

  List<ChatRoom> get _visibleRooms {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return _rooms;

    return _rooms
        .where((room) {
          final text = '${room.partnerName} ${room.lastMessage ?? ''}';
          return text.toLowerCase().contains(query);
        })
        .toList(growable: false);
  }

  Future<void> _openRoom(ChatRoom room) async {
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChatRoomPage(api: widget.api, room: room),
      ),
    );

    if (mounted) {
      await _loadRooms(showLoading: false);
    }
  }

  bool get _compactHeader => !_loading && _error == null && _rooms.isEmpty;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: SwapifyColors.primary,
      ),
      child: Scaffold(
        backgroundColor: SwapifyColors.surface,
        body: Column(
          children: [
            ChatBrandHeader(
              compact: _compactHeader,
              onSearchChanged: (value) => setState(() => _query = value),
            ),
            Expanded(child: _buildRoomList(_visibleRooms)),
          ],
        ),
      ),
    );
  }

  Widget _buildRoomList(List<ChatRoom> rooms) {
    if (_loading && _rooms.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: SwapifyColors.primary),
      );
    }

    if (_error != null && _rooms.isEmpty) return _errorState();

    return RefreshIndicator(
      color: SwapifyColors.primary,
      onRefresh: () => _loadRooms(showLoading: false),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (rooms.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: constraints.maxHeight,
                  child: _query.trim().isNotEmpty
                      ? _noResults()
                      : _emptyState(),
                ),
              ],
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.only(top: 16, bottom: 24),
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: rooms.length,
            itemBuilder: (context, index) => _roomTile(rooms[index]),
          );
        },
      ),
    );
  }

  Widget _errorState() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 20 / 14,
              color: SwapifyColors.danger,
            ),
          ),
          const SizedBox(height: 16),
          ChatPillButton(
            label: 'Try again',
            onPressed: () => unawaited(_loadRooms()),
          ),
        ],
      ),
    ),
  );

  Widget _noResults() => const Center(
    child: Text(
      'No conversations match your search.',
      style: TextStyle(
        fontSize: 14,
        height: 20 / 14,
        color: SwapifyColors.neutral90,
      ),
    ),
  );

  Widget _emptyState() => Center(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _EmptyArt(),
          const SizedBox(height: 12),
          Text(
            'No conversations yet',
            textAlign: TextAlign.center,
            style: chatSerif(
              size: 24,
              height: 32,
              color: SwapifyColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Once you propose or accept a swap, you can chat with your swap '
            'partner here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 20 / 14,
              color: SwapifyColors.neutral90,
            ),
          ),
          const SizedBox(height: 12),
          ChatPillButton(
            label: 'Discover pieces',
            onPressed: widget.onDiscover,
          ),
        ],
      ),
    ),
  );

  Widget _roomTile(ChatRoom room) {
    final unread = room.unreadCount > 0;
    final preview = room.lastMessage?.trim();
    final previewText = preview != null && preview.isNotEmpty
        ? preview
        : (room.isActive ? 'Start a conversation' : 'Chat closed');
    final sentAt = room.lastMessageAt;
    final stamp = sentAt == null ? '' : chatListStamp(sentAt);

    return InkWell(
      onTap: () => unawaited(_openRoom(room)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            ChatAvatar(
              name: room.partnerName,
              size: 52,
              fontSize: 14,
              lineHeight: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          room.partnerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            height: 24 / 16,
                            fontWeight: FontWeight.w600,
                            color: SwapifyColors.primary,
                          ),
                        ),
                      ),
                      if (stamp.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Text(
                          stamp,
                          style: TextStyle(
                            fontSize: 10,
                            height: 12 / 10,
                            color: unread
                                ? SwapifyColors.primary
                                : SwapifyColors.neutral70,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          previewText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            height: 20 / 14,
                            fontWeight: unread
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: unread
                                ? SwapifyColors.text
                                : SwapifyColors.muted,
                          ),
                        ),
                      ),
                      if (unread) ...[
                        const SizedBox(width: 8),
                        Container(
                          constraints: const BoxConstraints(
                            minWidth: 20,
                            minHeight: 20,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: SwapifyColors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            room.unreadCount > 99
                                ? '99+'
                                : '${room.unreadCount}',
                            style: const TextStyle(
                              fontSize: 10,
                              height: 12 / 10,
                              fontWeight: FontWeight.w600,
                              color: SwapifyColors.surface,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const ChatIcon(
                        ChatGlyph.arrowLeftRight,
                        size: 12,
                        color: SwapifyColors.secondary70,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: FutureBuilder<SwapRequest?>(
                          future: _swapRequestFor(room.swapRequestId),
                          builder: (context, snapshot) {
                            final swap = snapshot.data;
                            final label = swap == null
                                ? 'Swap request #${room.swapRequestId}'
                                : '${swap.requested.name} ↔ ${swap.offered.name}';
                            return Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                height: 12 / 10,
                                color: SwapifyColors.secondary70,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ilustrasi empty state (Figma "Empty Art", 220x200).
class _EmptyArt extends StatelessWidget {
  const _EmptyArt();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 220,
    height: 200,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 15,
          top: 10,
          child: SvgPicture.asset(
            'assets/images/chat/empty_circle.svg',
            width: 190,
            height: 190,
            excludeFromSemantics: true,
          ),
        ),
        Positioned(
          left: 190.3,
          top: 20,
          child: SvgPicture.asset(
            'assets/images/chat/empty_star.svg',
            width: 13.3,
            height: 12.7,
            excludeFromSemantics: true,
          ),
        ),
        Positioned(
          left: 20,
          top: 40,
          child: SvgPicture.asset(
            'assets/images/chat/empty_dot.svg',
            width: 10,
            height: 10,
            excludeFromSemantics: true,
          ),
        ),
        Positioned(
          left: 13.7,
          top: -5.7,
          child: MascotMotion(
            style: MascotMotionStyle.breathe,
            child: SvgPicture.asset(
              'assets/images/chat/mascot_rest.svg',
              width: 192.7,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ],
    ),
  );
}
