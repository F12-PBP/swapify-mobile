import 'package:flutter/material.dart';

import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/features/swaps/models/swap_request.dart';

/// The bold Fraunces heading style used across the swap screens.
TextStyle swapHeading(
  double size, {
  required double lineHeight,
  required Color color,
}) => TextStyle(
  fontFamily: 'Fraunces',
  fontSize: size,
  height: lineHeight / size,
  letterSpacing: 0,
  fontWeight: FontWeight.w700,
  // The font file defaults to its heaviest weight and smallest optical size.
  fontVariations: [
    const FontVariation('wght', 700),
    FontVariation('opsz', size),
  ],
  color: color,
);

/// Drops Material's default letter spacing, which the design doesn't use.
class SwapTextStyle extends StatelessWidget {
  const SwapTextStyle({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    style: const TextStyle(letterSpacing: 0),
    child: child,
  );
}

class SwapStatusBadge extends StatelessWidget {
  const SwapStatusBadge({super.key, required this.status});

  final SwapStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, background) = switch (status) {
      SwapStatus.pending => (SwapifyColors.pending, SwapifyColors.pendingSoft),
      SwapStatus.accepted => (SwapifyColors.success, SwapifyColors.successSoft),
      SwapStatus.rejected => (SwapifyColors.warning, SwapifyColors.warningSoft),
      SwapStatus.cancelled => (SwapifyColors.danger, SwapifyColors.dangerSoft),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 10,
          height: 1.2,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

/// A rounded photo of a piece, or a hanger when there is none to show.
class SwapPiecePhoto extends StatelessWidget {
  const SwapPiecePhoto({
    super.key,
    required this.piece,
    required this.height,
    this.width,
  });

  final SwapPiece piece;
  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    const placeholder = ColoredBox(
      color: SwapifyColors.neutral30,
      child: Center(
        child: Icon(
          Icons.checkroom_outlined,
          size: 32,
          color: SwapifyColors.neutral60,
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: width ?? double.infinity,
        height: height,
        child: piece.imageUrl.isEmpty
            ? placeholder
            : Image.network(
                piece.imageUrl,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}

/// The grab handle at the top of the swap bottom sheets.
class SwapSheetHandle extends StatelessWidget {
  const SwapSheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: SwapifyColors.neutral50,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}

/// Opens a bottom sheet with the rounded look and scrim from the design.
Future<T?> showSwapSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: SwapifyColors.surface,
      barrierColor: SwapifyColors.neutral120.withValues(alpha: .45),
      clipBehavior: Clip.antiAlias,
      constraints: const BoxConstraints(maxWidth: 600),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SwapTextStyle(child: Builder(builder: builder)),
    );

final swapFilledButton = FilledButton.styleFrom(
  minimumSize: const Size(0, 44),
  visualDensity: VisualDensity.standard,
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  foregroundColor: SwapifyColors.neutral20,
  backgroundColor: SwapifyColors.primary,
  textStyle: const TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0,
    fontWeight: FontWeight.w600,
  ),
);

final swapOutlinedButton = OutlinedButton.styleFrom(
  minimumSize: const Size(0, 44),
  visualDensity: VisualDensity.standard,
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);
