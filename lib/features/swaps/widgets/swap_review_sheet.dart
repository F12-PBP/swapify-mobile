import 'package:flutter/material.dart';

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
  final _comment = TextEditingController();
  int _rating = 0;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.controller.review(widget.swap, _rating, _comment.text);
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
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      20,
      10,
      20,
      34 +
          MediaQuery.paddingOf(context).bottom +
          MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        const SwapSheetHandle(),
        Text(
          'Rate & Review',
          style: swapHeading(24, lineHeight: 32, color: SwapifyColors.primary),
        ),
        Text('How was your swap with ${widget.swap.partner}?'),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var star = 1; star <= 5; star++)
              IconButton(
                onPressed: _sending
                    ? null
                    : () => setState(() => _rating = star),
                tooltip: star == 1 ? '1 star' : '$star stars',
                isSelected: star <= _rating,
                iconSize: 36,
                color: SwapifyColors.secondary,
                icon: const Icon(Icons.star_outline_rounded),
                selectedIcon: const Icon(
                  Icons.star_rounded,
                  color: SwapifyColors.secondary,
                ),
              ),
          ],
        ),
        TextField(
          controller: _comment,
          enabled: !_sending,
          minLines: 3,
          maxLines: 5,
          maxLength: 1000,
          style: const TextStyle(fontSize: 14, height: 20 / 14),
          decoration: InputDecoration(
            hintText: 'Tell others how it went (optional)',
            hintStyle: const TextStyle(color: SwapifyColors.muted),
            filled: true,
            fillColor: SwapifyColors.neutral30,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        if (_error != null)
          Text(
            _error!,
            style: const TextStyle(fontSize: 12, color: SwapifyColors.danger),
          ),
        FilledButton(
          style: swapFilledButton,
          onPressed: _rating == 0 || _sending ? null : _send,
          child: Text(_sending ? 'Sending…' : 'Send review'),
        ),
      ],
    ),
  );
}
