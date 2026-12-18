import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class LiveStreamPulse extends StatefulWidget {
  final bool active;
  const LiveStreamPulse({super.key, required this.active});

  @override
  State<LiveStreamPulse> createState() => _LiveStreamPulseState();
}

class _LiveStreamPulseState extends State<LiveStreamPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.active ? AppColors.accent : AppColors.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) {
              final scale = widget.active ? (1 + 0.6 * _ctrl.value) : 1.0;
              final alpha = widget.active ? (1 - _ctrl.value) : 0.6;
              return Stack(
                alignment: Alignment.center,
                children: [
                  if (widget.active)
                    Container(
                      width: 10 * scale,
                      height: 10 * scale,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color.withOpacity(alpha * 0.4),
                      ),
                    ),
                  Container(
                    width: 6,
                    height: 6,
                    decoration:
                        BoxDecoration(shape: BoxShape.circle, color: color),
                  ),
                ],
              );
            },
          ),
          const SizedBox(width: 8),
          Text(
            widget.active ? 'LIVE INTELLIGENCE' : 'STREAM PAUSED',
            style: TextStyle(
              color: color,
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
