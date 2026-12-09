import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
    this.radius = 12,
  });

  final SwapPiece piece;
  final double height;
  final double? width;
  final double radius;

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
      borderRadius: BorderRadius.circular(radius),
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

/// The scrolling, evenly spaced contents of a swap bottom sheet.
class SwapSheetBody extends StatelessWidget {
  const SwapSheetBody({super.key, required this.children});

  final List<Widget> children;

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
      spacing: 20,
      children: [const SwapSheetHandle(), ...children],
    ),
  );
}

/// Title, subtitle and close button at the top of a swap bottom sheet.
class SwapSheetHeader extends StatelessWidget {
  const SwapSheetHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.badge,
  });

  final String title;
  final Widget subtitle;
  final Widget? badge;

  @override
  Widget build(BuildContext context) => Row(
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
                  title,
                  style: swapHeading(
                    24,
                    lineHeight: 32,
                    color: SwapifyColors.primary,
                  ),
                ),
                ?badge,
              ],
            ),
            subtitle,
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
}

/// A pill that can be switched on and off, as used for filters and tags.
class SwapChip extends StatelessWidget {
  const SwapChip({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: active,
    child: Material(
      color: active ? SwapifyColors.primaryDark : SwapifyColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: StadiumBorder(
        side: active
            ? BorderSide.none
            : const BorderSide(color: SwapifyColors.neutral60, width: 1.2),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              height: 1.5,
              letterSpacing: 0,
              fontWeight: FontWeight.w600,
              color: active ? SwapifyColors.background : SwapifyColors.muted,
            ),
          ),
        ),
      ),
    ),
  );
}

/// A label with a grey multi-line text box under it.
class SwapTextBox extends StatelessWidget {
  const SwapTextBox({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    required this.enabled,
    required this.maxLength,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final bool enabled;
  final int maxLength;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Text(label, style: swapSectionLabel),
      TextField(
        controller: controller,
        enabled: enabled,
        minLines: 4,
        maxLines: 6,
        maxLength: maxLength,
        style: const TextStyle(
          fontSize: 14,
          height: 20 / 14,
          letterSpacing: 0,
          color: SwapifyColors.neutral100,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintMaxLines: 3,
          hintStyle: const TextStyle(color: SwapifyColors.neutral70),
          // The limit still applies; the design just has no counter.
          counterText: '',
          filled: true,
          fillColor: SwapifyColors.neutral30,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    ],
  );
}

/// An error shown inside a sheet, read out by screen readers.
class SwapErrorText extends StatelessWidget {
  const SwapErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: const TextStyle(
        fontSize: 12,
        height: 16 / 12,
        color: SwapifyColors.danger,
      ),
    ),
  );
}

const swapSectionLabel = TextStyle(
  fontSize: 14,
  height: 20 / 14,
  fontWeight: FontWeight.w600,
  color: SwapifyColors.primaryDeep,
);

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
