import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter/material.dart';

class MobileFrame extends StatelessWidget {
  const MobileFrame({required this.child, this.isWeb, super.key});

  final Widget child;

  @visibleForTesting
  final bool? isWeb;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (!(isWeb ?? kIsWeb) || media.size.width <= 500) return child;

    return ColoredBox(
      color: const Color(0xFF101729),
      child: Center(
        child: SizedBox(
          width: 390,
          height: 844,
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
