import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/features/swaps/models/swap_dates.dart';
import 'package:swapify_mobile/features/swaps/models/swap_request.dart';
import 'package:swapify_mobile/features/swaps/state/swaps_controller.dart';
import 'package:swapify_mobile/features/swaps/widgets/swap_bits.dart';

/// Where the person wants to go after closing the sheet.
enum SwapDestination { chat, transaction }

/// The sheet's answer: the destination and the up-to-date request.
typedef SwapSheetResult = ({SwapDestination destination, SwapRequest swap});

class SwapDetailSheet extends StatefulWidget {
  const SwapDetailSheet({
    super.key,
    required this.controller,
    required this.swap,
  });

  final SwapsController controller;
  final SwapRequest swap;

  @override
  State<SwapDetailSheet> createState() => _SwapDetailSheetState();
}

class _SwapDetailSheetState extends State<SwapDetailSheet> {
  late SwapRequest _swap = widget.swap;
  SwapAction? _running;
  String? _error;

  Future<void> _run(SwapAction action) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmDialog(action: action, swap: _swap),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _running = action;
      _error = null;
    });
    try {
      final updated = await widget.controller.act(_swap.id, action);
      if (mounted) setState(() => _swap = updated);
    } catch (error) {
      if (mounted) setState(() => _error = swapErrorMessage(error));
      // A refusal usually means the request changed under us: show the truth.
      if (error is ApiException && error.status == 409) await _reload();
    } finally {
      if (mounted) setState(() => _running = null);
    }
  }

  Future<void> _reload() async {
    try {
      final updated = await widget.controller.reload(_swap.id);
      if (mounted) setState(() => _swap = updated);
    } catch (_) {
      // The reason for the refusal is already on screen.
    }
  }

  void _leaveFor(SwapDestination destination) =>
      Navigator.pop(context, (destination: destination, swap: _swap));

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      20,
      10,
      20,
      34 + MediaQuery.paddingOf(context).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        const SwapSheetHandle(),
        _header(),
        _exchange(),
        if (_swap.message.trim().isNotEmpty) _message(),
        if (_error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              style: const TextStyle(
                fontSize: 12,
                height: 16 / 12,
                color: SwapifyColors.danger,
              ),
            ),
          ),
        ?_actions(),
      ],
    ),
  );

  String get _subtitle {
    final who = _swap.isReceived
        ? 'Requested by ${_swap.requester}'
        : 'Requested from ${_swap.owner}';
    return '$who · ${fullSwapDate(_swap.createdAt)}';
  }

  Widget _header() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Swap Detail',
                  style: swapHeading(
                    24,
                    lineHeight: 32,
                    color: SwapifyColors.primary,
                  ),
                ),
                SwapStatusBadge(status: _swap.status),
              ],
            ),
            Text(
              _subtitle,
              style: const TextStyle(
                fontSize: 12,
                height: 16 / 12,
                color: SwapifyColors.muted,
              ),
            ),
          ],
        ),
      ),
      IconButton(
        onPressed: () => Navigator.pop(context),
        tooltip: 'Close',
        style: IconButton.styleFrom(
          backgroundColor: SwapifyColors.neutral30,
          fixedSize: const Size.square(36),
          minimumSize: const Size.square(36),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: SvgPicture.asset('assets/images/swaps/close.svg', width: 18),
      ),
    ],
  );

  Widget _exchange() => Row(
    spacing: 8,
    children: [
      Expanded(
        child: _PieceTile(label: 'Requested', piece: _swap.requested),
      ),
      Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: SwapifyColors.primary,
          shape: BoxShape.circle,
        ),
        child: SvgPicture.asset('assets/images/swaps/swap.svg', width: 17),
      ),
      Expanded(
        child: _PieceTile(label: 'Offered', piece: _swap.offered),
      ),
    ],
  );

  Widget _message() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      const Text(
        'Message',
        style: TextStyle(
          fontSize: 14,
          height: 20 / 14,
          fontWeight: FontWeight.w600,
          color: SwapifyColors.primaryDeep,
        ),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: SwapifyColors.neutral30,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          _swap.message.trim(),
          style: const TextStyle(
            fontSize: 14,
            height: 20 / 14,
            color: SwapifyColors.neutral100,
          ),
        ),
      ),
    ],
  );

  Widget? _actions() {
    final buttons = [
      if (_swap.actions.contains(SwapAction.reject))
        _outlined('Reject', SwapAction.reject),
      if (_swap.actions.contains(SwapAction.accept))
        FilledButton(
          style: swapFilledButton,
          onPressed: _running == null ? () => _run(SwapAction.accept) : null,
          child: _label('Accept', SwapAction.accept),
        ),
      if (_swap.actions.contains(SwapAction.cancel))
        _outlined('Cancel request', SwapAction.cancel),
      if (_swap.chatRoomId != null)
        OutlinedButton(
          style: swapOutlinedButton,
          onPressed: () => _leaveFor(SwapDestination.chat),
          child: const Text('Open Chat'),
        ),
      if (_swap.transactionId != null)
        FilledButton(
          style: swapFilledButton,
          onPressed: () => _leaveFor(SwapDestination.transaction),
          child: const Text('View transaction', textAlign: TextAlign.center),
        ),
    ];
    if (buttons.isEmpty) return null;
    return Row(
      spacing: 12,
      children: [for (final button in buttons) Expanded(child: button)],
    );
  }

  Widget _outlined(String text, SwapAction action) => OutlinedButton(
    style: swapOutlinedButton,
    onPressed: _running == null ? () => _run(action) : null,
    child: _label(text, action),
  );

  Widget _label(String text, SwapAction action) => _running == action
      ? const SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : Text(text);
}

class _PieceTile extends StatelessWidget {
  const _PieceTile({required this.label, required this.piece});

  final String label;
  final SwapPiece piece;

  @override
  Widget build(BuildContext context) => Material(
    color: SwapifyColors.neutral20,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: SwapifyColors.border),
      borderRadius: BorderRadius.circular(16),
    ),
    child: InkWell(
      onTap: () => showDialog<void>(
        context: context,
        builder: (_) => _PieceDialog(piece: piece),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(11, 11, 11, 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            SwapPiecePhoto(piece: piece, height: 96),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                height: 1.2,
                color: SwapifyColors.neutral70,
              ),
            ),
            Text(
              piece.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                height: 20 / 14,
                letterSpacing: 0,
                fontWeight: FontWeight.w600,
                color: SwapifyColors.neutral120,
                decoration: TextDecoration.underline,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A closer look at one piece, with the details the swap endpoint sends.
class _PieceDialog extends StatelessWidget {
  const _PieceDialog({required this.piece});

  final SwapPiece piece;

  static String _readable(String value) {
    final words = value.replaceAll('_', ' ');
    return words[0].toUpperCase() + words.substring(1);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: SwapifyColors.surface,
    scrollable: true,
    content: SizedBox(
      width: 320,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          SwapPiecePhoto(piece: piece, height: 280),
          Text(
            piece.name,
            style: swapHeading(
              20,
              lineHeight: 28,
              color: SwapifyColors.neutral120,
            ),
          ),
          Text(
            [
              for (final part in [piece.type, piece.size, piece.condition])
                if (part.isNotEmpty) _readable(part),
            ].join(' · '),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Close'),
      ),
    ],
  );
}

class _ConfirmDialog extends StatelessWidget {
  const _ConfirmDialog({required this.action, required this.swap});

  final SwapAction action;
  final SwapRequest swap;

  @override
  Widget build(BuildContext context) {
    final (title, body, confirm) = switch (action) {
      SwapAction.accept => (
        'Accept this swap?',
        'Both pieces will be reserved, and a chat will open so you can plan '
            'the handover.',
        'Accept swap',
      ),
      SwapAction.reject => (
        'Reject this swap?',
        '${swap.requester} will see that you passed on this offer.',
        'Reject swap',
      ),
      SwapAction.cancel => (
        'Cancel this request?',
        'You can send a new one later if the piece is still available.',
        'Yes, cancel it',
      ),
    };
    return AlertDialog(
      backgroundColor: SwapifyColors.surface,
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Not now'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirm),
        ),
      ],
    );
  }
}
