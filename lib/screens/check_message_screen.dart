import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/accessibility_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';

/// Paste or share a message / link / payment text and get an on-device verdict.
class CheckMessageScreen extends StatefulWidget {
  const CheckMessageScreen({super.key});

  @override
  State<CheckMessageScreen> createState() => _CheckMessageScreenState();
}

class _CheckMessageScreenState extends State<CheckMessageScreen>
    with WidgetsBindingObserver {
  final _controller = TextEditingController();
  ScamVerdict? _verdict;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AccessibilityService.onSharedText(_receiveShared);
    _pickUpShared();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _pickUpShared();
  }

  Future<void> _pickUpShared() async {
    final text = await AccessibilityService.takeSharedText();
    if (text != null && text.trim().isNotEmpty) _receiveShared(text);
  }

  void _receiveShared(String text) {
    if (!mounted) return;
    _controller.text = text;
    _check();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text == null) return;
    _controller.text = data!.text!;
    _check();
  }

  Future<void> _check() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() => _busy = true);
    final v = await AccessibilityService.analyze(text);
    if (!mounted) return;
    setState(() {
      _verdict = v;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          const Text('Check a message',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text(
            'Paste an SMS, WhatsApp message, link or payment request. '
            'It is checked on your phone and never uploaded. '
            'You can also use Share → ScamShield from any app.',
            style: TextStyle(color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: AppSpacing.lg),
          GlassCard(
            child: TextField(
              controller: _controller,
              minLines: 5,
              maxLines: 10,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                hintText: 'Paste the message here…',
                hintStyle: TextStyle(color: AppColors.textMuted),
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _paste,
                icon: const Icon(Icons.content_paste_rounded),
                label: const Text('Paste & check'),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: FilledButton.icon(
                onPressed: _busy ? null : _check,
                icon: const Icon(Icons.shield_rounded),
                label: const Text('Check'),
              ),
            ),
          ]),
          const SizedBox(height: AppSpacing.lg),
          if (_verdict != null) _VerdictCard(verdict: _verdict!),
        ],
      ),
    );
  }
}

class _VerdictCard extends StatelessWidget {
  final ScamVerdict verdict;
  const _VerdictCard({required this.verdict});

  Color get _color => verdict.isSafe
      ? AppColors.safe
      : verdict.isHigh
          ? AppColors.highRisk
          : AppColors.suspicious;

  String get _title => verdict.isSafe
      ? 'No scam signs found'
      : verdict.isHigh
          ? 'Very likely a scam'
          : 'Looks suspicious';

  IconData get _icon => verdict.isSafe
      ? Icons.verified_rounded
      : verdict.isHigh
          ? Icons.gpp_bad_rounded
          : Icons.warning_amber_rounded;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderColor: _color.withOpacity(0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(_icon, color: _color, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_title,
                      style: TextStyle(
                          color: _color,
                          fontSize: 18,
                          fontWeight: FontWeight.w700)),
                  if (!verdict.isSafe)
                    Text(verdict.type,
                        style: const TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            ),
          ]),
          if (verdict.isSafe) ...[
            const SizedBox(height: 12),
            const Text(
              'This is not a guarantee. Never share OTPs, UPI PINs or CVV, and '
              'never approve a payment request to "receive" money.',
              style: TextStyle(color: AppColors.textSecondary, height: 1.4),
            ),
          ] else ...[
            const SizedBox(height: 14),
            const Text('Why',
                style: TextStyle(
                    color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            for (final r in verdict.reasons)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('•  ', style: TextStyle(color: _color)),
                    Expanded(
                        child: Text(r,
                            style: const TextStyle(
                                color: AppColors.textSecondary, height: 1.35))),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            const Text('What to do',
                style: TextStyle(
                    color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(_advice(verdict.type),
                style: const TextStyle(
                    color: AppColors.textSecondary, height: 1.4)),
            const SizedBox(height: 10),
            const Text(
              'Lost money? Call 1930 right away and report at cybercrime.gov.in. '
              'Speed matters.',
              style: TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }

  static String _advice(String type) {
    switch (type) {
      case 'Digital arrest / fake authority':
        return 'No agency arrests anyone over a call or video call, or asks for '
            'money to "verify" you. Hang up, do not pay, and tell a family '
            'member now. Call 1930.';
      case 'UPI collect-request / refund trick':
        return 'You never enter a PIN or scan a QR to receive money. Do not '
            'approve the request. Block the sender.';
      case 'OTP / PIN theft':
        return 'Never share an OTP, PIN or CVV with anyone, including "bank '
            'staff". Hang up and call the number on your card.';
      case 'Malicious APK':
        return 'Do not install apps sent in chats. They can read your OTPs and '
            'empty your account. Delete the file.';
      case 'Fake KYC / account block':
        return 'Banks do not block accounts over SMS links. Do not click. Open '
            'your bank\'s official app or visit the branch.';
      case 'Phishing link':
        return 'Do not open the link or enter any details. Type the official '
            'website address yourself.';
      default:
        return 'Do not click links, call back, or pay. Check with the real '
            'organisation through its official app or number.';
    }
  }
}
