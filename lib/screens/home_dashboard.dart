import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../providers/settings_provider.dart';
import '../providers/threat_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_backdrop.dart';
import '../widgets/glass_card.dart';
import '../widgets/live_stream_pulse.dart';
import '../widgets/screen_protection_card.dart';
import '../widgets/section_header.dart';
import '../widgets/suspicious_message_card.dart';

class HomeDashboard extends StatefulWidget {
  const HomeDashboard({super.key});

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final p = context.read<ThreatProvider>();
      await p.bootstrap();
      if (context.read<SettingsProvider>().consentRealtimeStream) {
        p.startStream();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<ThreatProvider>();
    final sp = context.watch<SettingsProvider>();

    return Scaffold(
      body: AmbientBackdrop(
        child: SafeArea(
          child: RefreshIndicator(
            color: AppColors.accent,
            backgroundColor: AppColors.bgElev,
            onRefresh: () => tp.bootstrap(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 100),
              children: [
                _topBar(context, tp, sp),
                const SizedBox(height: AppSpacing.lg),
                const ScreenProtectionCard(),
                const SizedBox(height: AppSpacing.xl),
                _heroCounters(context, tp),
                const SizedBox(height: AppSpacing.xl),
                _osintSummary(context, tp),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(
                  label: 'SCAMS CAUGHT ON YOUR SCREEN',
                  icon: Icons.podcasts,
                ),
                if (tp.loading && tp.threats.isEmpty)
                  ...List.generate(3, (i) => _skeleton())
                else if (tp.threats.isEmpty)
                  _emptyState()
                else
                  ...tp.threats.map((t) => Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppSpacing.md),
                        child: SuspiciousMessageCard(
                          event: t,
                          autoBlurHighRisk: sp.autoBlurHighRisk,
                          onTap: () => context.push('/threat/${t.id}'),
                        )
                            .animate()
                            .fadeIn(duration: 350.ms)
                            .slideY(begin: 0.05, curve: Curves.easeOut),
                      )),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(
      BuildContext context, ThreatProvider tp, SettingsProvider sp) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              colors: [Color(0xFF1E2D55), Color(0xFF0A0F1F)],
            ),
            border:
                Border.all(color: AppColors.accent.withOpacity(0.4)),
          ),
          child: const Icon(Icons.shield_moon_rounded,
              size: 20, color: AppColors.accent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppConfig.appName,
                  style: AppTheme.h1(context).copyWith(fontSize: 18)),
              const Text(
                'Behavioral threat intelligence',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
              ),
            ],
          ),
        ),
        LiveStreamPulse(active: tp.streamActive),
      ],
    );
  }

  Widget _heroCounters(BuildContext context, ThreatProvider tp) {
    return Row(
      children: [
        Expanded(
            child: _counter(context, 'Total Vulnerabilities', tp.activeHigh + tp.activeSuspicious,
                AppColors.highRisk, Icons.security)),
      ],
    );
  }

  Widget _counter(BuildContext c, String label, int v, Color color, IconData ic) {
    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(ic, size: 14, color: color),
          ),
          const SizedBox(height: 10),
          Text('$v',
              style: AppTheme.display(c).copyWith(fontSize: 22, color: color)),
          Text(label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
              )),
        ],
      ),
    );
  }

  Widget _osintSummary(BuildContext context, ThreatProvider tp) {
    final vulnerableCount = tp.activeHigh + tp.activeSuspicious;
    return GlassCard(
      gradient: AppGradients.cardGlow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.security, size: 16, color: AppColors.violet),
              const SizedBox(width: 8),
              Text('Vulnerable Messages Detected',
                  style: AppTheme.h2(context).copyWith(fontSize: 14)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _miniMetric(context, '$vulnerableCount', 'Total Vulnerable'),
              const SizedBox(width: 18),
              _miniMetric(context, '${tp.threats.length}', 'Recent Signals'),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.violetSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.violet.withOpacity(0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock_outline, size: 14, color: AppColors.violet),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Logging the app, sender group/name, and anonymized snippet for your review.',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 11.5,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniMetric(BuildContext c, String v, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(v,
            style: AppTheme.display(c)
                .copyWith(fontSize: 20, color: AppColors.accent)),
        Text(label,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 10.5,
              letterSpacing: 0.4,
            )),
      ],
    );
  }

  Widget _skeleton() {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      height: 140,
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
    ).animate(onPlay: (c) => c.repeat()).shimmer(
        duration: 1400.ms,
        color: AppColors.bgElev.withOpacity(0.8));
  }

  Widget _emptyState() {
    return GlassCard(
      child: Column(
        children: [
          const Icon(Icons.inbox_outlined,
              size: 36, color: AppColors.textMuted),
          const SizedBox(height: 10),
          const Text('No active signals — feed is calm.',
              style: TextStyle(color: AppColors.textPrimary, fontSize: 14)),
          const SizedBox(height: 6),
          const Text(
            'ScamShield will surface anonymized behavioral signals here when they appear.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
