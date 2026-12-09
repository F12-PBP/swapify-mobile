import 'package:flutter/material.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';

import '../profile.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.profile, this.radius = 42});
  final Profile profile;
  final double radius;
  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: SwapifyColors.primaryLight,
    foregroundColor: SwapifyColors.primary,
    foregroundImage: profile.photoUrl == null || profile.photoUrl!.isEmpty
        ? null
        : NetworkImage(profile.photoUrl!),
    child: Text(
      profile.displayName.isEmpty
          ? '?'
          : profile.displayName.substring(0, 1).toUpperCase(),
      style: const TextStyle(fontFamily: 'Fraunces', fontSize: 28),
    ),
  );
}
