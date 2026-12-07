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
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Transform.rotate(
        angle: -0.314,
        child: SizedBox(
          width: 24,
          height: 24,
          child: SvgPicture.asset('${assetPath}logo.svg'),
        ),
      ),
      const SizedBox(width: 6),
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
      TextFormField(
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
          counterStyle: const TextStyle(color: Color(0xff988385), fontSize: 10),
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
