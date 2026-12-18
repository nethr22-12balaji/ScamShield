import 'package:flutter/material.dart';

import '../models/risk_level.dart';
import '../theme/app_theme.dart';

class RiskBadge extends StatelessWidget {
  final RiskLevel level;
  final bool compact;
  const RiskBadge({super.key, required this.level, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: level.softColor,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: level.color.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(level.icon, size: compact ? 12 : 14, color: level.color),
          SizedBox(width: compact ? 4 : 6),
          Text(
            compact ? level.short : level.label,
            style: TextStyle(
              color: level.color,
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}
