import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class HighRiskBlurOverlay extends StatefulWidget {
  final Widget child;
  final String message;

  const HighRiskBlurOverlay({
    super.key,
    required this.child,
    this.message = 'Potential manipulative or unsafe interaction detected.\nTap to reveal.',
  });

  @override
  State<HighRiskBlurOverlay> createState() => _HighRiskBlurOverlayState();
}

class _HighRiskBlurOverlayState extends State<HighRiskBlurOverlay> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (!_revealed)
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _revealed = true),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: AppGradients.highRiskFade,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                          color: AppColors.highRisk.withOpacity(0.4)),
                    ),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    alignment: Alignment.center,
                    child: Row(
                      children: [
                        const Icon(Icons.shield_moon_outlined,
                            color: AppColors.highRisk, size: 20),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            widget.message,
                            style: const TextStyle(
                              color: AppColors.highRisk,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              height: 1.35,
                            ),
                          ),
                        ),
                        const Icon(Icons.visibility_outlined,
                            color: AppColors.highRisk, size: 18),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (_revealed)
          Positioned(
            top: 6,
            right: 6,
            child: GestureDetector(
              onTap: () => setState(() => _revealed = false),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.bgDeep.withOpacity(0.7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.visibility_off_outlined,
                    size: 14, color: AppColors.textSecondary),
              ),
            ),
          ),
      ],
    );
  }
}
