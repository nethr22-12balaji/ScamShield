import 'package:flutter/material.dart';

import '../services/accessibility_service.dart';
import '../theme/app_theme.dart';
import 'glass_card.dart';

/// The main switch of the app: live on-screen scam detection.
/// Shows what is missing (accessibility service / overlay permission) and
/// takes the user straight to the right Android setting.
class ScreenProtectionCard extends StatefulWidget {
  const ScreenProtectionCard({super.key});

  @override
  State<ScreenProtectionCard> createState() => _ScreenProtectionCardState();
}

class _ScreenProtectionCardState extends State<ScreenProtectionCard>
    with WidgetsBindingObserver {
  bool _accessibility = false;
  bool _overlay = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // The user returns from Android Settings -> re-check.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final a = await AccessibilityService.isAccessibilityEnabled();
    final o = await AccessibilityService.hasOverlayPermission();
    if (!mounted) return;
    setState(() {
      _accessibility = a;
      _overlay = o;
    });
  }

  bool get _active => _accessibility && _overlay;

  Future<void> _turnOn() async {
    try {
      // Opens overlay permission first, then accessibility settings.
      await AccessibilityService.startScanner();
    } catch (_) {
      // Native side asks the user to grant overlay first; they come back and tap again.
    }
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final color = _active ? AppColors.safe : AppColors.suspicious;
    return GlassCard(
      borderColor: color.withOpacity(0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(
                _active
                    ? Icons.shield_rounded
                    : Icons.shield_outlined,
                color: color,
                size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _active ? 'Screen protection is ON' : 'Screen protection is OFF',
                    style: TextStyle(
                        color: color,
                        fontSize: 18,
                        fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _active
                        ? 'ScamShield is reading scam messages, links and payment screens as you use your phone, and warns you on screen.'
                        : 'Turn this on so ScamShield can warn you about scams in SMS, WhatsApp, browsers and payment apps.',
                    style: const TextStyle(
                        color: AppColors.textSecondary, height: 1.35),
                  ),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 12),
          _step('Show warnings over other apps', _overlay),
          _step('Read on-screen text (Accessibility)', _accessibility),
          if (!_active) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _turnOn,
                icon: const Icon(Icons.power_settings_new_rounded),
                label: Text(_overlay ? 'Open Accessibility settings' : 'Grant permissions'),
              ),
            ),
          ],
          const SizedBox(height: 8),
          const Text(
            'Text is analysed on your phone only. Password fields are never read.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _step(String label, bool done) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(children: [
          Icon(done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              size: 18, color: done ? AppColors.safe : AppColors.textMuted),
          const SizedBox(width: 8),
          Text(label,
              style: const TextStyle(color: AppColors.textSecondary)),
        ]),
      );
}
