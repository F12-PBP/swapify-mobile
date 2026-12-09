import 'package:flutter/material.dart';

class MobileFrame extends StatelessWidget {
  const MobileFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width < 600) return child;

    return ColoredBox(
      color: const Color(0xFF101729),
      child: Center(
        child: SizedBox(
          width: 360,
          child: LayoutBuilder(
            builder: (context, constraints) => MediaQuery(
              data: media.copyWith(
                size: Size(constraints.maxWidth, constraints.maxHeight),
                padding: EdgeInsets.zero,
                viewPadding: EdgeInsets.zero,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
