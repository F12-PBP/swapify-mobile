import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_theme.dart';
import '../../core/motion/app_motion.dart';

const assetPath = 'assets/images/onboarding/';
const darkRed = SwapifyColors.primary;
const mutedText = Color(0xff5c4e4f);
const fieldFill = Color(0xfff5f3f3);

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 32,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 56.448,
          height: 13.709,
          child: ClipRect(
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned(
                  left: -11.973,
                  top: -36.987,
                  width: 79.79,
                  height: 87.68,
                  child: Image.asset(
                    '${assetPath}welcome_brand.png',
                    fit: BoxFit.fill,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 4),
        const Text(
          'Swapify',
          style: TextStyle(
            fontFamily: 'Fraunces',
            fontSize: 25.6,
            fontWeight: FontWeight.w600,
            letterSpacing: -1.2,
            color: darkRed,
          ),
        ),
        const Text(
          '.',
          style: TextStyle(
            fontFamily: 'Fraunces',
            fontSize: 25.6,
            fontWeight: FontWeight.w600,
            color: SwapifyColors.secondary,
          ),
        ),
      ],
    ),
  );
}

class DesignHeading extends StatelessWidget {
  const DesignHeading({super.key, required this.title, required this.subtitle});
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontFamily: 'Fraunces',
          fontSize: 30,
          height: 1.2,
          fontWeight: FontWeight.w700,
          color: darkRed,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        subtitle,
        style: const TextStyle(fontSize: 14, height: 20 / 14, color: mutedText),
      ),
    ],
  );
}

class DesignField extends StatelessWidget {
  const DesignField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.validator,
    this.obscureText = false,
    this.suffix,
    this.maxLines = 1,
    this.maxLength,
    this.onChanged,
    this.textCapitalization = TextCapitalization.none,
  });
  final String label, hint;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final bool obscureText;
  final Widget? suffix;
  final int maxLines;
  final int? maxLength;
  final void Function(String)? onChanged;
  final TextCapitalization textCapitalization;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: darkRed,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 8),
      AnimatedSize(
        duration: AppMotion.duration(context, AppMotion.transition),
        curve: AppMotion.curve,
        alignment: Alignment.topCenter,
        child: TextFormField(
          controller: controller,
          validator: validator,
          obscureText: obscureText,
          maxLines: maxLines,
          maxLength: maxLength,
          onChanged: onChanged,
          textCapitalization: textCapitalization,
          style: const TextStyle(fontSize: 14, color: Color(0xff302627)),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xffaa989a), fontSize: 14),
            filled: true,
            fillColor: fieldFill,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 13,
            ),
            suffixIcon: suffix,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(maxLines > 1 ? 20 : 28),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(maxLines > 1 ? 20 : 28),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(maxLines > 1 ? 20 : 28),
              borderSide: const BorderSide(color: darkRed),
            ),
            counterStyle: const TextStyle(
              color: Color(0xff988385),
              fontSize: 10,
            ),
          ),
        ),
      ),
    ],
  );
}

class DesignButton extends StatelessWidget {
  const DesignButton({
    super.key,
    required this.label,
    this.onPressed,
    this.outline = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool outline;
  @override
  Widget build(BuildContext context) => PressFeedback(
    enabled: onPressed != null,
    child: SizedBox(
      height: 44,
      width: double.infinity,
      child: outline
          ? OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
              child: Text(label),
            )
          : FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: darkRed,
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text(label),
            ),
    ),
  );
}

class MascotBackdrop extends StatelessWidget {
  const MascotBackdrop({
    super.key,
    required this.child,
    this.complete = false,
    this.phase = 0,
    this.loop = 0,
  });
  final Widget child;
  final bool complete;

  /// Where the mascot is in its motion loop (0→1). The glow breathes, the
  /// dashed ring turns a little and the dots drift with it; at 0 everything
  /// sits in its resting place.
  final double phase;

  /// Finished loops, so the ring keeps turning from where it stopped.
  final int loop;

  @override
  Widget build(BuildContext context) {
    final t = phase;
    // Both are 0 with no speed at the start and end of a loop, so the short
    // rest between loops looks like a natural pause.
    final breath = (1 - math.cos(2 * math.pi * t)) / 2;
    final sway = math.sin(2 * math.pi * t) * breath;
    final turn =
        (loop % 30 + Curves.easeInOutSine.transform(t)) * 12 * math.pi / 180;
    Widget drift(Offset offset, Widget child) =>
        Transform.translate(offset: offset, child: child);

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 360,
        height: 360,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.scale(
              scale: 1 + .03 * breath,
              child: SvgPicture.asset(
                'assets/images/auth/${complete ? 'complete' : 'welcome'}_circle.svg',
                width: 300,
                height: 300,
              ),
            ),
            Transform.rotate(
              angle: turn,
              child: Opacity(
                opacity: .5,
                child: Image.asset(
                  'assets/images/auth/${complete ? 'complete' : 'welcome'}_ring.png',
                  width: 360,
                  height: 360,
                ),
              ),
            ),
            if (!complete) ...[
              Positioned(
                left: 25,
                top: 70,
                child: drift(
                  Offset(3 * sway, -10 * breath),
                  SvgPicture.asset(
                    'assets/images/auth/welcome_dot_1.svg',
                    width: 14,
                    height: 14,
                  ),
                ),
              ),
              Positioned(
                right: 35,
                bottom: 100,
                child: drift(
                  Offset(-6 * sway, 6 * breath),
                  SvgPicture.asset(
                    'assets/images/auth/welcome_dot_2.svg',
                    width: 10,
                    height: 10,
                  ),
                ),
              ),
              Positioned(
                right: -15,
                top: 20,
                child: drift(
                  Offset(-4 * breath, 8 * sway),
                  Transform.scale(
                    scale: 1 + .08 * breath,
                    child: SvgPicture.asset(
                      'assets/images/auth/welcome_dot_3.svg',
                      width: 70,
                      height: 70,
                    ),
                  ),
                ),
              ),
            ],
            child,
          ],
        ),
      ),
    );
  }
}
