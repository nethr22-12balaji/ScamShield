import 'package:flutter/material.dart';

import '../models/risk_level.dart';
import '../theme/app_theme.dart';
import 'glass_card.dart';

class ExplainableWarningPanel extends StatelessWidget {
  final RiskLevel level;
  final double confidence;
  final List<String> indicators;
  final String reasoning;
  final String? multilingualNotes;

  const ExplainableWarningPanel({
    super.key,
    required this.level,
    required this.confidence,
    required this.indicators,
    required this.reasoning,
    this.multilingualNotes,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderColor: level.color.withOpacity(0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.psychology_alt_outlined,
                  size: 18, color: AppColors.violet),
              const SizedBox(width: 8),
              Text('Explainable AI Reasoning',
                  style: AppTheme.h2(context).copyWith(fontSize: 15)),
              const Spacer(),
              _confidenceRing(context),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: level.softColor,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: level.color.withOpacity(0.35)),
            ),
            child: Text(
              reasoning,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Detected behavioral indicators',
              style: AppTheme.label(context)),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: indicators
                .map((i) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.bgElev,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: AppColors.borderSoft),
                      ),
                      child: Text(
                        i,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ))
                .toList(),
          ),
          if (multilingualNotes != null && multilingualNotes!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                const Icon(Icons.translate, size: 14, color: AppColors.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    multilingualNotes!,
                    style: AppTheme.mono(context, color: AppColors.accent),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _confidenceRing(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: CircularProgressIndicator(
              value: confidence,
              strokeWidth: 4,
              backgroundColor: AppColors.bgElev,
              valueColor: AlwaysStoppedAnimation(level.color),
            ),
          ),
          Text(
            '${(confidence * 100).toStringAsFixed(0)}',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
