import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../theme/app_theme.dart';

class PlatformChip extends StatelessWidget {
  final String platform;
  const PlatformChip({super.key, required this.platform});

  static IconData _icon(String p) {
    switch (p) {
      case Platforms.gaming:
        return Icons.sports_esports_rounded;
      case Platforms.voiceChat:
        return Icons.headset_mic_rounded;
      case Platforms.socialDM:
        return Icons.chat_bubble_outline_rounded;
      case Platforms.publicChat:
        return Icons.forum_outlined;
      case Platforms.forum:
        return Icons.menu_book_outlined;
      case Platforms.livestream:
        return Icons.live_tv_outlined;
      default:
        return Icons.public;
    }
  }

  static Color _color(String p) {
    switch (p) {
      case Platforms.gaming:
        return AppColors.platformGaming;
      case Platforms.voiceChat:
        return AppColors.platformChat;
      case Platforms.socialDM:
        return AppColors.platformSocial;
      case Platforms.publicChat:
        return AppColors.platformChat;
      case Platforms.forum:
        return AppColors.platformForum;
      case Platforms.livestream:
        return AppColors.platformGaming;
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _color(platform);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.withOpacity(0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: c.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon(platform), size: 13, color: c),
          const SizedBox(width: 6),
          Text(
            platform,
            style: TextStyle(
              color: c,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}
