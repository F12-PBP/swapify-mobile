import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum AppMessageKind { info, success, error }

void showAppMessage(
  BuildContext context,
  String message, {
  AppMessageKind kind = AppMessageKind.info,
}) {
  final icon = switch (kind) {
    AppMessageKind.success => Icons.check_circle_outline_rounded,
    AppMessageKind.error => Icons.error_outline_rounded,
    AppMessageKind.info => Icons.info_outline_rounded,
  };
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: SwapifyColors.primary,
        elevation: 6,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Row(
          children: [
            Icon(icon, size: 20, color: const Color(0xFFE6DDB5)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 13,
                  height: 1.4,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        showCloseIcon: true,
        closeIconColor: Colors.white,
      ),
    );
}
