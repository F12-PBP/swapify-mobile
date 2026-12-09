import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/features/swaps/models/swap_request.dart';
import 'package:swapify_mobile/features/swaps/state/swaps_controller.dart';
import 'package:swapify_mobile/features/swaps/widgets/swap_bits.dart';

/// Rates the other person after a completed swap. Pops `true` once sent.
class SwapReviewSheet extends StatefulWidget {
  const SwapReviewSheet({
    super.key,
    required this.controller,
    required this.swap,
  });

  final SwapsController controller;
  final SwapRequest swap;

  @override
  State<SwapReviewSheet> createState() => _SwapReviewSheetState();
}

class _SwapReviewSheetState extends State<SwapReviewSheet> {
  static const _tags = ['On time', 'As described', 'Friendly', 'Well packed'];
  static const _verdicts = [
    'Tap a star to rate',
    'Not great',
    'Could be better',
    'It was okay',
    'Great swap!',
    'Loved it!',
  ];

  final _comment = TextEditingController();
  final _chosen = <String>{};
  int _rating = 0;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  /// The API has no tags, so the chosen ones open the comment.
  String get _fullComment => [
    if (_chosen.isNotEmpty) '${_tags.where(_chosen.contains).join(' · ')}.',
    _comment.text.trim(),
  ].join(' ').trim();

  void _toggle(String tag) => setState(() {
    if (!_chosen.remove(tag)) _chosen.add(tag);
  });

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.controller.review(widget.swap, _rating, _fullComment);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = swapErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) => SwapSheetBody(
    children: [
      const SwapSheetHeader(
        title: 'How was your swap?',
        subtitle: Text(
          'Your honest review helps our community swap with confidence.',
          style: TextStyle(
            fontSize: 14,
            height: 20 / 14,
            color: SwapifyColors.neutral90,
          ),
        ),
      ),
      _partner(),
      _stars(),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final tag in _tags)
            SwapChip(
              label: tag,
              active: _chosen.contains(tag),
              onTap: () => _toggle(tag),
            ),
        ],
      ),
      SwapTextBox(
        label: 'A few thoughtful words for ${widget.swap.partner}',
        hint: 'What made the exchange special?',
        controller: _comment,
        enabled: !_sending,
        // Leaves room for the tags within the API's 1,000 characters.
        maxLength: 900,
      ),
      if (_error != null) SwapErrorText(_error!),
      FilledButton(
        style: swapFilledButton,
        onPressed: _rating == 0 || _sending ? null : _send,
        child: Text(_sending ? 'Sending…' : 'Share my review'),
      ),
    ],
  );

  Widget _partner() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: SwapifyColors.neutral20,
      border: Border.all(color: SwapifyColors.border),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      spacing: 12,
      children: [
        SwapPiecePhoto(piece: widget.swap.theirPiece, width: 48, height: 48),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                widget.swap.partner,
                style: const TextStyle(
                  fontSize: 14,
                  height: 20 / 14,
                  fontWeight: FontWeight.w600,
                  color: SwapifyColors.neutral120,
                ),
              ),
              Text(
                '${widget.swap.theirPiece.name} ↔ ${widget.swap.myPiece.name}',
                style: const TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  color: SwapifyColors.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _stars() => Column(
    spacing: 8,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var star = 1; star <= 5; star++)
            IconButton(
              onPressed: _sending ? null : () => setState(() => _rating = star),
              tooltip: star == 1 ? '1 star' : '$star stars',
              isSelected: star <= _rating,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              constraints: const BoxConstraints(),
              style: const ButtonStyle(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: SvgPicture.asset(
                star <= _rating
                    ? 'assets/images/swaps/rating_on.svg'
                    : 'assets/images/swaps/rating_off.svg',
                width: 36,
              ),
            ),
        ],
      ),
      Text(
        _verdicts[_rating],
        style: const TextStyle(
          fontSize: 14,
          height: 20 / 14,
          fontWeight: FontWeight.w600,
          color: SwapifyColors.pending,
        ),
      ),
    ],
  );
}
