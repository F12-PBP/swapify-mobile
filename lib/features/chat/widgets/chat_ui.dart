import 'dart:ui' show FontVariation;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:swapify_mobile/core/theme/app_theme.dart';

/// Lucide icons yang dipakai di layar Chat (grid 24x24, stroke 2).
enum ChatGlyph {
  chevronLeft('<path d="m15 18-6-6 6-6"/>'),
  chevronRight('<path d="m9 18 6-6-6-6"/>'),
  ellipsisVertical(
    '<circle cx="12" cy="12" r="1"/><circle cx="12" cy="5" r="1"/>'
    '<circle cx="12" cy="19" r="1"/>',
  ),
  plus('<path d="M5 12h14"/><path d="M12 5v14"/>'),
  sendHorizontal(
    '<path d="M3.714 3.048a.498.498 0 0 0-.683.627l2.843 7.627a2 2 0 0 1 0 '
    '1.396l-2.842 7.627a.498.498 0 0 0 .682.627l18-8.5a.5.5 0 0 0 0-.904z"/>'
    '<path d="M6 12h16"/>',
  ),
  pencil(
    '<path d="M21.174 6.812a1 1 0 0 0-3.986-3.987L3.842 16.174a2 2 0 0 0-.5.83'
    'l-1.321 4.352a.5.5 0 0 0 .623.622l4.353-1.32a2 2 0 0 0 .83-.497z"/>'
    '<path d="m15 5 4 4"/>',
  ),
  search('<circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/>'),
  arrowLeftRight(
    '<path d="M8 3 4 7l4 4"/><path d="M4 7h16"/>'
    '<path d="m16 21 4-4-4-4"/><path d="M20 17H4"/>',
  );

  const ChatGlyph(this.body);
  final String body;
}

class ChatIcon extends StatelessWidget {
  const ChatIcon(
    this.glyph, {
    super.key,
    required this.size,
    required this.color,
  });

  final ChatGlyph glyph;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" '
    'viewBox="0 0 24 24" fill="none" stroke="#000000" stroke-width="2" '
    'stroke-linecap="round" stroke-linejoin="round">${glyph.body}</svg>',
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    excludeFromSemantics: true,
  );
}

/// Fraunces Bold dengan axis SOFT 0 / WONK 1, seperti di Figma.
TextStyle chatSerif({
  required double size,
  required double height,
  required Color color,
}) => TextStyle(
  fontFamily: 'Fraunces',
  fontSize: size,
  height: height / size,
  fontWeight: FontWeight.w700,
  color: color,
  fontVariations: const [FontVariation('SOFT', 0), FontVariation('WONK', 1)],
);

String _firstChar(String value) => String.fromCharCode(value.runes.first);

/// "Nadia" -> "NA", "Lefi Jelek" -> "LJ".
String chatInitials(String name) {
  final words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) return '?';
  if (words.length >= 2) {
    return (_firstChar(words[0]) + _firstChar(words[1])).toUpperCase();
  }
  final letters = words.first.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
  if (letters.isEmpty) return _firstChar(words.first).toUpperCase();
  return letters.substring(0, letters.length >= 2 ? 2 : 1).toUpperCase();
}

class ChatAvatar extends StatelessWidget {
  const ChatAvatar({
    super.key,
    required this.name,
    required this.size,
    required this.fontSize,
    required this.lineHeight,
  });

  final String name;
  final double size;
  final double fontSize;
  final double lineHeight;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      color: SwapifyColors.primary20,
      shape: BoxShape.circle,
    ),
    child: Text(
      chatInitials(name),
      style: TextStyle(
        fontSize: fontSize,
        height: lineHeight / fontSize,
        fontWeight: FontWeight.w600,
        color: SwapifyColors.primary,
      ),
    ),
  );
}

/// Tombol pill maroon (Figma: "Discover pieces").
class ChatPillButton extends StatelessWidget {
  const ChatPillButton({super.key, required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A000000),
          blurRadius: 32,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Material(
      color: SwapifyColors.primary,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              height: 20 / 14,
              fontWeight: FontWeight.w600,
              color: SwapifyColors.neutral20,
            ),
          ),
        ),
      ),
    ),
  );
}