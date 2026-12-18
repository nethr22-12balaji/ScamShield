import 'package:flutter/material.dart';

import '../models/risk_level.dart';
import '../models/threat_event.dart';
import '../theme/app_theme.dart';
import '../utils/time_fmt.dart';
import 'glass_card.dart';
import 'high_risk_blur_overlay.dart';
import 'platform_chip.dart';
import 'risk_badge.dart';

class SuspiciousMessageCard extends StatelessWidget {
  final ThreatEvent event;
  final VoidCallback? onTap;
  final bool autoBlurHighRisk;

  const SuspiciousMessageCard({
    super.key,
    required this.event,
    this.onTap,
    this.autoBlurHighRisk = true,
  });

  @override
  Widget build(BuildContext context) {
    final isHigh = event.riskLevel == RiskLevel.highRisk;

    return GlassCard(
      onTap: onTap,
      borderColor: event.riskLevel.color.withOpacity(0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              RiskBadge(level: event.riskLevel),
              const Spacer(),
              Text(
                TimeFmt.relative(event.detectedAt),
                style: AppTheme.mono(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              const Icon(Icons.phone_android, size: 14, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text(event.appName, style: AppTheme.mono(context, color: AppColors.textPrimary)),
              const SizedBox(width: 12),
              const Icon(Icons.group, size: 14, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  event.senderName,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // Sample snippet — sanitized; high-risk blurred by default.
          isHigh && autoBlurHighRisk
              ? HighRiskBlurOverlay(child: _snippet(context))
              : _snippet(context),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Icon(Icons.insights, size: 14, color: AppColors.accent),
              const SizedBox(width: 6),
              Text(
                'Confidence ${(event.confidence * 100).toStringAsFixed(0)}%',
                style: AppTheme.mono(context, color: AppColors.accent),
              ),
              const Spacer(),
              const Icon(Icons.arrow_forward_ios_rounded,
                  size: 12, color: AppColors.textMuted),
            ],
          ),
        ],
      ),
    );
  }

  Widget _snippet(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.bgElev.withOpacity(0.55),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        event.sampleSnippet,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 13,
          height: 1.4,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }
}
