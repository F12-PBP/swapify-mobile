import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/core/widgets/swapy/mascot_motion.dart';

import 'chat_ui.dart';

/// Header maroon halaman Messages (Figma 18 & 20).
/// [compact] = versi empty state: tanpa search dan tanpa maskot.
class ChatBrandHeader extends StatelessWidget {
  const ChatBrandHeader({
    super.key,
    this.compact = false,
    this.onSearchChanged,
    this.onCompose,
  });

  final bool compact;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onCompose;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: ColoredBox(
        color: SwapifyColors.primary,
        child: Padding(
          padding: EdgeInsets.only(top: topInset),
          child: Stack(
            children: [
              Positioned(
                top: compact ? -40 : -39,
                right: compact ? -50 : -30,
                width: 200,
                height: 200,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: SwapifyColors.primaryDark,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              if (!compact)
                Positioned(
                  top: 11.3,
                  right: 42.6,
                  width: 126.9,
                  child: MascotMotion(
                    style: MascotMotionStyle.wave,
                    child: SvgPicture.asset(
                      'assets/images/chat/mascot_hello.svg',
                      width: 126.9,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(20, 4, 20, compact ? 24 : 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Messages',
                          style: chatSerif(
                            size: 30,
                            height: 36,
                            color: SwapifyColors.surface,
                          ),
                        ),
                        _compose(),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const SizedBox(
                      width: 220,
                      child: Text(
                        'Plan the handover with fellow swappers.',
                        style: TextStyle(
                          fontSize: 14,
                          height: 20 / 14,
                          color: SwapifyColors.primarySoft,
                        ),
                      ),
                    ),
                    if (!compact) ...[const SizedBox(height: 14), _search()],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _compose() => Semantics(
    button: true,
    label: 'New message',
    child: Material(
      color: const Color(0x29FFFFFF),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onCompose,
        child: const SizedBox.square(
          dimension: 40,
          child: Center(
            child: ChatIcon(
              ChatGlyph.pencil,
              size: 18,
              color: SwapifyColors.surface,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _search() => Container(
    height: 44,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: SwapifyColors.surface,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      children: [
        const ChatIcon(
          ChatGlyph.search,
          size: 18,
          color: SwapifyColors.neutral70,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            onChanged: onSearchChanged,
            textInputAction: TextInputAction.search,
            cursorColor: SwapifyColors.primary,
            style: const TextStyle(
              fontSize: 14,
              height: 20 / 14,
              color: SwapifyColors.neutral120,
            ),
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintText: 'Find a conversation',
              hintStyle: TextStyle(
                fontSize: 14,
                height: 20 / 14,
                color: SwapifyColors.neutral60,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
