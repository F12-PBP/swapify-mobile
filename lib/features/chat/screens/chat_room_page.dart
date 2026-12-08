import 'dart:async';

import 'package:flutter/material.dart';

import '/core/api/api_client.dart';
import 'chat_repository.dart';

class ChatRoomPage extends StatefulWidget {
  const ChatRoomPage({
    super.key,
    required this.api,
    required this.room,
  });

  final ApiClient api;
  final ChatRoom room;

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  late final ChatRepository _repository;
  late bool _isActive;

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
    _isActive = widget.room.isActive;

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
        final target = (_scrollController.offset +
                newMaxExtent -
                oldMaxExtent)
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
      final message = await _repository.sendMessage(
        widget.room.id,
        text,
      );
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

  Widget _messageList() {
    if (_loadingInitial && _messages.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_messages.isEmpty) {
      return ListView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(
            height: 220,
            child: Center(child: Text('No messages yet. Say hello!')),
          ),
        ],
      );
    }

    final hasOlderButton = _hasOlder;
    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length + (hasOlderButton ? 1 : 0),
      itemBuilder: (context, index) {
        if (hasOlderButton && index == 0) {
          return Center(
            child: TextButton(
              onPressed: _loadingOlder
                  ? null
                  : () => unawaited(_loadOlder()),
              child: Text(
                _loadingOlder ? 'Loading…' : 'Load older messages',
              ),
            ),
          );
        }

        final messageIndex = index - (hasOlderButton ? 1 : 0);
        return _messageBubble(_messages[messageIndex]);
      },
    );
  }

  Widget _messageBubble(ChatMessage message) {
    final colors = Theme.of(context).colorScheme;
    final alignment =
        message.isMine ? Alignment.centerRight : Alignment.centerLeft;
    final background =
        message.isMine ? colors.primaryContainer : colors.surface;

    final localTime = message.sentAt.toLocal();
    final time =
        '${localTime.hour.toString().padLeft(2, '0')}:'
        '${localTime.minute.toString().padLeft(2, '0')}';

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: message.isMine
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Text(message.text),
              const SizedBox(height: 4),
              Text(
                time,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _composer() {
    if (!_isActive) {
      return const SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'This chat is closed because the swap is no longer active.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _composerController,
                minLines: 1,
                maxLines: 4,
                maxLength: 2000,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => unawaited(_send()),
                decoration: const InputDecoration(
                  hintText: 'Write a message',
                  border: OutlineInputBorder(),
                  counterText: '',
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Send message',
              onPressed: _sending ? null : () => unawaited(_send()),
              icon: _sending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.room.partnerName),
            Text(
              _isActive ? 'Active swap' : 'Chat closed',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Reload messages',
            onPressed: () => unawaited(
              _loadInitial(showSpinner: true),
            ),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_error != null)
            Container(
              width: double.infinity,
              color: Theme.of(context).colorScheme.errorContainer,
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              child: Text(_error!),
            ),
          Expanded(child: _messageList()),
          _composer(),
        ],
      ),
    );
  }
}