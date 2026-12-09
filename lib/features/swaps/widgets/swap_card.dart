import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/features/swaps/models/swap_dates.dart';
import 'package:swapify_mobile/features/swaps/models/swap_request.dart';
import 'package:swapify_mobile/features/swaps/widgets/swap_bits.dart';

class SwapCard extends StatelessWidget {
  const SwapCard({
    super.key,
    required this.swap,
    required this.onTap,
    required this.onReview,
  });

  final SwapRequest swap;
  final VoidCallback onTap;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A450A12),
          offset: Offset(0, 2),
          blurRadius: 10,
        ),
      ],
    ),
    child: Material(
      color: SwapifyColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: SwapifyColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onTap,
        child: SwapTextStyle(
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwapPiecePhoto(piece: swap.theirPiece, width: 72, height: 88),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SwapStatusBadge(status: swap.status),
                          Flexible(
                            child: Text(
                              shortSwapDate(swap.createdAt),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _note,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        swap.theirPiece.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: swapHeading(
                          16,
                          lineHeight: 24,
                          color: SwapifyColors.neutral120,
                        ),
                      ),
                      _story(),
                      if (swap.canReview)
                        _ReviewButton(onPressed: onReview)
                      else
                        Text(swap.hint, style: _note),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _story() {
    const strong = TextStyle(fontWeight: FontWeight.w600);
    final closed =
        swap.status == SwapStatus.rejected ||
        swap.status == SwapStatus.cancelled;
    return Text.rich(
      TextSpan(
        children: [
          if (!swap.isReceived) const TextSpan(text: 'You asked '),
          TextSpan(text: swap.partner, style: strong),
          TextSpan(
            text: !swap.isReceived
                ? ' to swap it with your '
                : closed
                ? ' wanted to swap it with your '
                : ' wants to swap it with your ',
          ),
          TextSpan(text: swap.myPiece.name, style: strong),
        ],
      ),
      style: TextStyle(
        fontSize: 12,
        height: 16 / 12,
        color: swap.status == SwapStatus.pending
            ? SwapifyColors.neutral90
            : SwapifyColors.neutral120,
      ),
    );
  }

  static const _note = TextStyle(
    fontSize: 10,
    height: 1.2,
    color: SwapifyColors.neutral70,
  );
}

class _ReviewButton extends StatelessWidget {
  const _ReviewButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 32),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.standard,
      backgroundColor: SwapifyColors.secondary,
      foregroundColor: SwapifyColors.surface,
      textStyle: const TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 12,
        height: 16 / 12,
        letterSpacing: 0,
        fontWeight: FontWeight.w600,
      ),
    ),
    icon: SvgPicture.asset('assets/images/swaps/star.svg', width: 14),
    label: const Text('Rate & Review'),
  );
}
