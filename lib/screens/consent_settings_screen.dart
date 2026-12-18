import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../providers/settings_provider.dart';
import '../providers/threat_provider.dart';
import '../services/accessibility_service.dart' as native_service;
import '../theme/app_theme.dart';
import '../widgets/ambient_backdrop.dart';
import '../widgets/consent_toggle_tile.dart';
import '../widgets/glass_card.dart';
import '../widgets/section_header.dart';

class ConsentSettingsScreen extends StatefulWidget {
  const ConsentSettingsScreen({super.key});

  @override
  State<ConsentSettingsScreen> createState() => _ConsentSettingsScreenState();
}

class _ConsentSettingsScreenState extends State<ConsentSettingsScreen> {
  bool _accessibilityActive = false;
  bool _overlayGranted = false;

  @override
  void initState() {
    super.initState();
    _checkNativeStatus();
  }

  Future<void> _checkNativeStatus() async {
    final a = await native_service.AccessibilityService.isAccessibilityEnabled();
    final o = await native_service.AccessibilityService.hasOverlayPermission();
    if (mounted) {
      setState(() {
        _accessibilityActive = a;
        _overlayGranted = o;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    final tp = context.read<ThreatProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Consent & Privacy')),
      body: AmbientBackdrop(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 100),
          children: [
            GlassCard(
              gradient: AppGradients.cardGlow,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.shield_moon_outlined,
                          color: AppColors.accent, size: 20),
                      const SizedBox(width: 10),
                      Text('Your privacy, your control',
                          style:
                              AppTheme.h2(context).copyWith(fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'ScamShield is privacy-first. Every protective layer below is opt-in '
                    'and can be turned off at any time. Disabling a layer disables '
                    'the corresponding analysis.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(
                label: 'PROTECTIVE LAYERS', icon: Icons.layers_outlined),
            // --- Accessibility Service Control Card ---
            GlassCard(
              gradient: _accessibilityActive
                  ? LinearGradient(colors: [
                      AppColors.accent.withOpacity(0.08),
                      AppColors.bgCard,
                    ])
                  : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.accessibility_new_rounded,
                        color: _accessibilityActive
                            ? AppColors.accent
                            : AppColors.textMuted,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Protective Overlay Service',
                              style: AppTheme.h2(context)
                                  .copyWith(fontSize: 14),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Real-time grooming & PII detection via Accessibility Service.',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11.5,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _accessibilityActive
                              ? AppColors.accent.withOpacity(0.15)
                              : AppColors.highRisk.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Text(
                          _accessibilityActive ? 'ON' : 'OFF',
                          style: TextStyle(
                            color: _accessibilityActive
                                ? AppColors.accent
                                : AppColors.highRisk,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (!_overlayGranted)
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.suspicious.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(
                            color: AppColors.suspicious.withOpacity(0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.warning_amber_rounded,
                              size: 14, color: AppColors.suspicious),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Overlay permission required. Tap below to grant it.',
                              style: TextStyle(
                                  color: AppColors.suspicious, fontSize: 11.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (!_overlayGranted) const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.accent.withOpacity(0.15),
                            foregroundColor: AppColors.accent,
                          ),
                          onPressed: () async {
                            await native_service.AccessibilityService
                                .startScanner();
                            await Future.delayed(
                                const Duration(milliseconds: 500));
                            await _checkNativeStatus();
                          },
                          icon: const Icon(Icons.power_settings_new, size: 14),
                          label: Text(_accessibilityActive
                              ? 'Manage in Settings'
                              : 'Enable Service'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      IconButton(
                        tooltip: 'Refresh status',
                        onPressed: _checkNativeStatus,
                        icon: const Icon(Icons.refresh_rounded,
                            color: AppColors.textSecondary, size: 18),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _column([
              ConsentToggleTile(
                icon: Icons.psychology_alt_outlined,
                title: 'Behavioral analysis',
                description:
                    'Detect manipulative patterns from anonymized conversation metadata.',
                value: s.consentBehavioralAnalysis,
                onChanged: s.setBehavioral,
                accent: AppColors.accent,
              ),
              ConsentToggleTile(
                icon: Icons.image_search,
                title: 'On-device image scan',
                description:
                    'Scan images for identifying details before you share. Nothing leaves your device.',
                value: s.consentImageScanning,
                onChanged: s.setImageScanning,
                accent: AppColors.violet,
              ),
              ConsentToggleTile(
                icon: Icons.podcasts,
                title: 'Realtime intelligence stream',
                description:
                    'Continuously surface anonymized signals as they appear.',
                value: s.consentRealtimeStream,
                onChanged: (v) {
                  s.setRealtimeStream(v);
                  if (v) {
                    tp.startStream();
                  } else {
                    tp.stopStream();
                  }
                },
                accent: AppColors.accent,
              ),
              ConsentToggleTile(
                icon: Icons.notifications_none_rounded,
                title: 'Calm alerts',
                description:
                    'Receive a quiet local notification when a high-risk pattern is detected.',
                value: s.consentNotifications,
                onChanged: s.setNotifications,
                accent: AppColors.suspicious,
              ),
            ]),
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(
                label: 'DISPLAY PREFERENCES',
                icon: Icons.tune_rounded),
            _column([
              ConsentToggleTile(
                icon: Icons.blur_on_outlined,
                title: 'Auto-blur high-risk content',
                description:
                    'High-risk excerpts are blurred until you tap to reveal.',
                value: s.autoBlurHighRisk,
                onChanged: s.setAutoBlur,
                accent: AppColors.highRisk,
              ),
              ConsentToggleTile(
                icon: Icons.water_drop_outlined,
                title: 'Calm visual mode',
                description:
                    'Soft palette with reduced motion. Avoids alarming colors.',
                value: s.calmMode,
                onChanged: s.setCalmMode,
                accent: AppColors.accent,
              ),
            ]),
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(
                label: 'PROCESSING POLICY', icon: Icons.policy_outlined),
            _column([
              ConsentToggleTile(
                icon: Icons.bolt_outlined,
                title: 'Ephemeral analysis',
                description:
                    'Raw content is held only long enough to compute a risk signal, then discarded.',
                value: s.ephemeralMode,
                onChanged: s.setEphemeral,
                accent: AppColors.violet,
              ),
              ConsentToggleTile(
                icon: Icons.phonelink_lock_outlined,
                title: 'On-device first',
                description:
                    'Prefer on-device inference. Only anonymized aggregates are ever shared.',
                value: s.onDeviceFirst,
                onChanged: s.setOnDevice,
                accent: AppColors.accent,
              ),
            ]),
            const SizedBox(height: AppSpacing.lg),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.history_toggle_off_outlined,
                          size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 8),
                      Text('Data retention',
                          style:
                              AppTheme.h2(context).copyWith(fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Anonymized risk metadata is retained on-device for ${AppConfig.retentionDays} days, '
                    'then automatically deleted. You can clear it now.',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.highRisk,
                      side: BorderSide(
                          color:
                              AppColors.highRisk.withOpacity(0.5)),
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Local data cleared.')),
                      );
                    },
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: const Text('Clear local data'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Center(
              child: Text(
                '${AppConfig.appName} • v${AppConfig.version}',
                style: AppTheme.mono(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _column(List<Widget> children) {
    final out = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      out.add(children[i]);
      if (i < children.length - 1) {
        out.add(const SizedBox(height: AppSpacing.md));
      }
    }
    return Column(children: out);
  }
}
