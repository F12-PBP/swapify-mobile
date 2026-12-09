import 'dart:async';

import 'package:flutter/material.dart';

import '/core/api/api_client.dart';
import 'chat_repository.dart';
import '/core/theme/app_theme.dart';
import '/features/swaps/data/swap_repository.dart';
import '/features/swaps/models/swap_request.dart';

import 'package:flutter/services.dart';
import 'package:swapify_mobile/features/chat/widgets/chat_time.dart';
import 'package:swapify_mobile/features/chat/widgets/chat_ui.dart';

class ChatRoomPage extends StatefulWidget {
  const ChatRoomPage({
    super.key,
    required this.api,
    required this.room,
    this.onBack,
  });

  final ApiClient api;
  final ChatRoom room;
  final VoidCallback? onBack;

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  late final ChatRepository _repository;
  late final SwapRepository _swapRepository;
  late bool _isActive;
  SwapRequest? _swapRequest;

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _composerController = TextEditingController();

  final List<ChatMessage> _messages = [];

  Timer? _pollTimer;
  bool _loadingInitial = true;
  bool _loadingOlder = false;
  bool _polling = false;
  bool _sending = false;
  bool _hasOlder = false;
  int? _nextBefore;
  int _lastMessageId = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repository = ChatRepository(widget.api);
    _swapRepository = SwapRepository(widget.api);
    _isActive = widget.room.isActive;

    unawaited(_loadSwapRequest());
    unawaited(_loadInitial());
    _pollTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(_pollNewMessages()),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _scrollController.dispose();
    _composerController.dispose();
    super.dispose();
  }

  String _errorText(Object error) {
    if (error is ApiException) {
      return 'HTTP ${error.status}: ${error.message}';
    }
    return 'Chat error: $error';
  }

  Future<void> _loadSwapRequest() async {
    try {
      final swap = await _swapRepository.fetch(widget.room.swapRequestId);
      if (mounted) setState(() => _swapRequest = swap);
    } catch (_) {
      // Chat still works if the swap summary cannot be loaded.
    }
  }

  Future<void> _loadInitial({bool showSpinner = false}) async {
    if (showSpinner) {
      setState(() {
        _loadingInitial = true;
        _error = null;
      });
    }

    try {
      final page = await _repository.loadLatestMessages(widget.room.id);
      if (!mounted) return;

      setState(() {
        _messages
          ..clear()
          ..addAll(page.messages);
        _isActive = page.isActive;
        _hasOlder = page.hasMore;
        _nextBefore = page.nextBefore;
        _lastMessageId = _messages.isEmpty ? 0 : _messages.last.id;
        _error = null;
      });

      await _markReadQuietly();
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) {
        setState(() => _loadingInitial = false);
        _scrollToBottom(jump: true);
      }
    }
  }

  Future<void> _pollNewMessages() async {
    if (_loadingInitial || _polling || !_isActive) return;

    _polling = true;
    final wasNearBottom = _isNearBottom;

    try {
      final page = await _repository.loadNewMessages(
        widget.room.id,
        after: _lastMessageId,
      );
      if (!mounted) return;

      final knownIds = _messages.map((message) => message.id).toSet();
      final incoming = page.messages
          .where((message) => !knownIds.contains(message.id))
          .toList(growable: false);

      setState(() {
        _isActive = page.isActive;
        if (incoming.isNotEmpty) {
          _messages
            ..addAll(incoming)
            ..sort((a, b) => a.id.compareTo(b.id));
          _lastMessageId = _messages.last.id;
        }
        _error = null;
      });

      if (incoming.any((message) => !message.isMine)) {
        await _markReadQuietly();
      }

      if (incoming.isNotEmpty && wasNearBottom) {
        _scrollToBottom();
      }
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      _polling = false;
    }
  }

  Future<void> _loadOlder() async {
    final before = _nextBefore;
    if (_loadingOlder || !_hasOlder || before == null) return;

    _loadingOlder = true;
    final oldMaxExtent = _scrollController.hasClients
        ? _scrollController.position.maxScrollExtent
        : 0.0;

    try {
      final page = await _repository.loadOlderMessages(
        widget.room.id,
        before: before,
      );
      if (!mounted) return;

      final knownIds = _messages.map((message) => message.id).toSet();
      final older = page.messages
          .where((message) => !knownIds.contains(message.id))
          .toList(growable: false);

      setState(() {
        _messages
          ..insertAll(0, older)
          ..sort((a, b) => a.id.compareTo(b.id));
        _hasOlder = page.hasMore;
        _nextBefore = page.nextBefore;
        _error = null;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scrollController.hasClients) return;

        final newMaxExtent = _scrollController.position.maxScrollExtent;
        final target = (_scrollController.offset + newMaxExtent - oldMaxExtent)
            .clamp(0.0, newMaxExtent)
            .toDouble();

        _scrollController.jumpTo(target);
      });
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      _loadingOlder = false;
    }
  }

  Future<void> _send() async {
    final text = _composerController.text.trim();
    if (text.isEmpty || !_isActive || _sending) return;

    setState(() {
      _sending = true;
      _error = null;
    });

    try {
      final message = await _repository.sendMessage(widget.room.id, text);
      if (!mounted) return;

      setState(() {
        if (_messages.every((item) => item.id != message.id)) {
          _messages
            ..add(message)
            ..sort((a, b) => a.id.compareTo(b.id));
        }
        if (message.id > _lastMessageId) {
          _lastMessageId = message.id;
        }
      });

      _composerController.clear();
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        if (error is ApiException && error.status == 409) {
          _isActive = false;
        }
        _error = _errorText(error);
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _markReadQuietly() async {
    try {
      await _repository.markRead(widget.room.id);
    } catch (_) {
      // Gagal memperbarui tanda baca tidak menghalangi chat ditampilkan.
    }
  }

  bool get _isNearBottom {
    if (!_scrollController.hasClients) return true;
    final position = _scrollController.position;
    return position.maxScrollExtent - position.pixels < 120;
  }

  void _scrollToBottom({bool jump = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;

      final end = _scrollController.position.maxScrollExtent;
      if (jump) {
        _scrollController.jumpTo(end);
      } else {
        _scrollController.animateTo(
          end,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  static const _thumbFallback = Icon(
    Icons.checkroom_rounded,
    size: 16,
    color: SwapifyColors.muted,
  );

  Widget _pieceThumb(String imageUrl) {
    return Container(
      width: 36,
      height: 36,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: SwapifyColors.neutral30,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SwapifyColors.surface, width: 2),
      ),
      child: imageUrl.isEmpty
          ? _thumbFallback
          : Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _thumbFallback,
            ),
    );
  }

  // ───────────────────────── Header ─────────────────────────

  Widget _header() {
    final name = widget.room.partnerName;
    final swap = _swapRequest;
    final subtitle = swap == null
        ? (_isActive ? 'Swap conversation' : 'Chat closed')
        : '${swap.requested.name} ↔ ${swap.offered.name}';

    return ColoredBox(
      color: SwapifyColors.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 7, 10),
          child: Row(
            children: [
              Semantics(
                button: true,
                label: 'Back to messages',
                child: Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap:
                        widget.onBack ??
                        () => Navigator.of(
                          context,
                          rootNavigator: true,
                        ).maybePop(),
                    child: const SizedBox.square(
                      dimension: 40,
                      child: Center(
                        child: ChatIcon(
                          ChatGlyph.chevronLeft,
                          size: 24,
                          color: SwapifyColors.neutral120,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ChatAvatar(name: name, size: 40, fontSize: 12, lineHeight: 16),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: chatSerif(
                        size: 16,
                        height: 24,
                        color: SwapifyColors.primary,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        height: 12 / 10,
                        color: SwapifyColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 1),
              PopupMenuButton<String>(
                tooltip: 'Chat options',
                padding: EdgeInsets.zero,
                color: SwapifyColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                onSelected: (value) {
                  if (value == 'refresh') {
                    unawaited(_loadInitial(showSpinner: true));
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'refresh',
                    child: Text('Refresh messages'),
                  ),
                ],
                child: const SizedBox.square(
                  dimension: 40,
                  child: Center(
                    child: ChatIcon(
                      ChatGlyph.ellipsisVertical,
                      size: 22,
                      color: SwapifyColors.neutral120,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────── Swap context ───────────────────────

  Widget _swapContext() {
    final swap = _swapRequest;
    final title = swap == null
        ? 'Swap request'
        : 'Swap request ${swap.status.label.toLowerCase()}';
    final description = swap == null
        ? 'Swap request #${widget.room.swapRequestId}'
        : '${swap.requested.name} ↔ ${swap.offered.name}';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      decoration: const BoxDecoration(
        color: SwapifyColors.surface,
        border: Border(bottom: BorderSide(color: SwapifyColors.border)),
      ),
      child: Material(
        color: SwapifyColors.warningSoft,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: SwapifyColors.yellow30),
        ),
        child: InkWell(
          onTap: swap == null ? null : () => _showSwapDetails(swap),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
            child: Row(
              children: [
                SizedBox(
                  width: 62,
                  height: 36,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 0,
                        child: _pieceThumb(swap?.requested.imageUrl ?? ''),
                      ),
                      Positioned(
                        left: 26,
                        child: _pieceThumb(swap?.offered.imageUrl ?? ''),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 16 / 12,
                          fontWeight: FontWeight.w600,
                          color: SwapifyColors.neutral120,
                        ),
                      ),
                      Text(
                        description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          height: 12 / 10,
                          color: SwapifyColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'View',
                  style: TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w600,
                    color: SwapifyColors.primary,
                  ),
                ),
                const SizedBox(width: 2),
                const ChatIcon(
                  ChatGlyph.chevronRight,
                  size: 14,
                  color: SwapifyColors.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSwapDetails(SwapRequest swap) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          decoration: const BoxDecoration(
            color: SwapifyColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Swap request ${swap.status.label.toLowerCase()}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: _pieceThumb(swap.requested.imageUrl),
                title: Text(swap.requested.name),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: _pieceThumb(swap.offered.imageUrl),
                title: Text(swap.offered.name),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────── Thread ─────────────────────────

  Widget _thread() =>
      ColoredBox(color: SwapifyColors.neutral20, child: _messageList());

  Widget _dayChip(String label) => Center(
    child: Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: SwapifyColors.border,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              height: 12 / 10,
              fontWeight: FontWeight.w600,
              color: SwapifyColors.neutral90,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _messageList() {
    if (_loadingInitial && _messages.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: SwapifyColors.primary),
      );
    }

    if (_messages.isEmpty) {
      return ListView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(
            height: 220,
            child: Center(
              child: Text(
                'No messages yet. Say hello!',
                style: TextStyle(
                  fontSize: 14,
                  height: 20 / 14,
                  color: SwapifyColors.neutral90,
                ),
              ),
            ),
          ),
        ],
      );
    }

    final items = <Widget>[];

    if (_hasOlder) {
      items.add(
        Center(
          child: TextButton(
            onPressed: _loadingOlder ? null : () => unawaited(_loadOlder()),
            style: TextButton.styleFrom(
              foregroundColor: SwapifyColors.primary,
              textStyle: const TextStyle(
                fontSize: 12,
                height: 16 / 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Text(_loadingOlder ? 'Loading…' : 'Load older messages'),
          ),
        ),
      );
    }

    DateTime? previous;
    for (final message in _messages) {
      final sentAt = message.sentAt.toLocal();
      if (previous == null || !isSameChatDay(previous, sentAt)) {
        items.add(_dayChip(chatDayLabel(sentAt)));
      }
      items.add(_messageBubble(message));
      previous = sentAt;
    }

    // Pesan menempel di bawah thread (Figma: justify-end, gap 10, padding 16).
    return LayoutBuilder(
      builder: (context, constraints) {
        final minHeight = constraints.maxHeight > 32
            ? constraints.maxHeight - 32
            : 0.0;

        return SingleChildScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  items[i],
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _messageBubble(ChatMessage message) {
    final isMine = message.isMine;
    final clock = chatClock(message.sentAt);
    final meta = isMine
        ? '$clock · ${message.isRead ? 'Read' : 'Sent'}'
        : clock;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: isMine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isMine ? SwapifyColors.primary : SwapifyColors.surface,
                border: isMine ? null : Border.all(color: SwapifyColors.border),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isMine ? 18 : 4),
                  bottomRight: Radius.circular(isMine ? 4 : 18),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Text(
                  message.text,
                  style: TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    color: isMine
                        ? SwapifyColors.surface
                        : SwapifyColors.neutral120,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            meta,
            style: const TextStyle(
              fontSize: 10,
              height: 12 / 10,
              color: SwapifyColors.neutral70,
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────────── Composer ─────────────────────────

  Widget _composer() {
    const topBorder = BoxDecoration(
      color: SwapifyColors.surface,
      border: Border(top: BorderSide(color: SwapifyColors.border)),
    );

    if (!_isActive) {
      return const DecoratedBox(
        decoration: topBorder,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'This chat is closed because the swap is no longer active.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 16 / 12,
                color: SwapifyColors.muted,
              ),
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: topBorder,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Tombol lampiran: visual saja (API chat saat ini teks saja).
              const Padding(
                padding: EdgeInsets.only(bottom: 2),
                child: Material(
                  color: SwapifyColors.neutral30,
                  shape: CircleBorder(),
                  child: SizedBox.square(
                    dimension: 40,
                    child: Center(
                      child: ChatIcon(
                        ChatGlyph.plus,
                        size: 20,
                        color: SwapifyColors.neutral120,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: SwapifyColors.neutral30,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      onTapOutside: (_) =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      controller: _composerController,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => unawaited(_send()),
                      cursorColor: SwapifyColors.primary,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 20 / 14,
                        color: SwapifyColors.neutral120,
                      ),
                      decoration: const InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        counterText: '',
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                        hintText: 'Write your message here',
                        hintStyle: TextStyle(
                          fontSize: 14,
                          height: 20 / 14,
                          color: SwapifyColors.neutral60,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Semantics(
                button: true,
                label: 'Send message',
                child: Material(
                  color: SwapifyColors.primary,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _sending ? null : () => unawaited(_send()),
                    child: SizedBox.square(
                      dimension: 44,
                      child: Center(
                        child: _sending
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: SwapifyColors.surface,
                                ),
                              )
                            : const ChatIcon(
                                ChatGlyph.sendHorizontal,
                                size: 20,
                                color: SwapifyColors.surface,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorBanner() => Container(
    width: double.infinity,
    color: SwapifyColors.dangerSoft,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Text(
      _error!,
      style: const TextStyle(
        fontSize: 12,
        height: 16 / 12,
        color: SwapifyColors.danger,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: SwapifyColors.surface,
        body: Column(
          children: [
            _header(),
            _swapContext(),
            if (_error != null) _errorBanner(),
            Expanded(child: _thread()),
            _composer(),
          ],
        ),
      ),
    );
  }
}
