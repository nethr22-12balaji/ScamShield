import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/mock_data.dart';
import '../models/risk_level.dart';
import '../models/threat_event.dart';
import '../providers/threat_provider.dart';
import '../theme/app_theme.dart';
import '../utils/time_fmt.dart';
import '../widgets/ambient_backdrop.dart';
import '../widgets/explainable_warning_panel.dart';
import '../widgets/glass_card.dart';
import '../widgets/high_risk_blur_overlay.dart';
import '../widgets/risk_badge.dart';

class ThreatDetailsScreen extends StatelessWidget {
  final String threatId;
  const ThreatDetailsScreen({super.key, required this.threatId});

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<ThreatProvider>();
    ThreatEvent? t = tp.findById(threatId);
    // Fallback to seed data so deep links / cold starts still demo well.
    if (t == null) {
      for (final s in MockData.seedThreats()) {
        if (s.id == threatId) {
          t = s;
          break;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(t?.id ?? 'Threat'),
        actions: [
          IconButton(
            tooltip: 'Privacy notice',
            onPressed: () => _showPrivacyNote(context),
            icon: const Icon(Icons.lock_outline),
          ),
        ],
      ),
      body: AmbientBackdrop(
        child: t == null ? _missing(context) : _content(context, t),
      ),
    );
  }

  Widget _content(BuildContext context, ThreatEvent t) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 100),
      children: [
        Row(
          children: [
            RiskBadge(level: t.riskLevel),
            const Spacer(),
            Text(TimeFmt.exact(t.detectedAt), style: AppTheme.mono(context)),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(t.id, style: AppTheme.display(context).copyWith(fontSize: 24)),
        const SizedBox(height: 6),
        // App and sender info
        Row(
          children: [
            const Icon(Icons.phone_android, size: 14, color: AppColors.textMuted),
            const SizedBox(width: 4),
            Text(t.appName, style: AppTheme.mono(context, color: AppColors.textPrimary)),
            const SizedBox(width: 16),
            const Icon(Icons.group, size: 14, color: AppColors.textMuted),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                t.senderName,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sanitized excerpt', style: AppTheme.label(context)),
              const SizedBox(height: 8),
              t.riskLevel == RiskLevel.highRisk
                  ? HighRiskBlurOverlay(child: _excerpt(t))
                  : _excerpt(t),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ExplainableWarningPanel(
          level: t.riskLevel,
          confidence: t.confidence,
          indicators: t.behavioralIndicators,
          reasoning: t.semanticReasoning,
          multilingualNotes: t.multilingualNotes,
        ),
        const SizedBox(height: AppSpacing.lg),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              context.read<ThreatProvider>().removeThreat(t.id);
              Navigator.of(context).pop();
            },
            icon: const Icon(Icons.shield_outlined, size: 18),
            label: const Text('Acknowledge'),
          ),
        ),
      ],
    );
  }

  Widget _excerpt(ThreatEvent t) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.bgElev.withOpacity(0.55),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        t.sampleSnippet,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 14,
          height: 1.45,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }

  Widget _missing(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.search_off, color: AppColors.textMuted, size: 36),
                SizedBox(height: 10),
                Text(
                  'Signal not found in current session.',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      );

  void _showPrivacyNote(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        title: const Text('Privacy notice'),
        content: const Text(
          'This view shows anonymized behavioral metadata only. Raw content is processed transiently and never stored. '
          'No identities, usernames, or accounts are shown.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close')),
        ],
      ),
    );
  }
}
