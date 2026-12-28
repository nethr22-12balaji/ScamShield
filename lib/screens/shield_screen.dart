import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n.dart';
import '../native.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'check_message_screen.dart';
import 'settings_screen.dart';

class ShieldScreen extends StatelessWidget {
  final void Function(int) onGoTo;
  const ShieldScreen({super.key, required this.onGoTo});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final on = s.protectionOn;

    return RefreshIndicator(
      onRefresh: s.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Row(
            children: [
              const Icon(Icons.shield_rounded, color: C.green, size: 26),
              const SizedBox(width: 8),
              const Text('ScamShield',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const Spacer(),
              IconButton(
                tooltip: context.tr('settings.title'),
                icon: const Icon(Icons.tune_rounded, size: 28),
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _Hero(on: on),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _Stat(s.today, context.tr('shield.today'))),
              const SizedBox(width: 10),
              Expanded(child: _Stat(s.thisWeek, context.tr('shield.week'))),
              const SizedBox(width: 10),
              Expanded(child: _Stat(s.detections.length, context.tr('shield.total'))),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _Quick(
                  icon: Icons.qr_code_scanner_rounded,
                  label: context.tr('shield.check_pay'),
                  onTap: () => onGoTo(1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Quick(
                  icon: Icons.sms_rounded,
                  label: context.tr('shield.check_msg'),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const CheckMessageScreen())),
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          Text(context.tr('shield.caught'),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          if (s.detections.isEmpty)
            Tile(
              child: Row(children: [
                const Icon(Icons.hourglass_empty_rounded, color: C.inkSoft),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(context.tr('shield.empty'),
                      style: const TextStyle(fontSize: 16, color: C.inkSoft, height: 1.4)),
                ),
              ]),
            )
          else
            for (final d in s.detections.take(30)) _DetectionTile(d),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final bool on;
  const _Hero({required this.on});

  @override
  Widget build(BuildContext context) {
    final fg = on ? C.green : const Color(0xFF8A5A00);
    return Tile(
      color: on ? C.greenSoft : C.amberSoft,
      border: on ? C.green : C.amber,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
                child: Icon(on ? Icons.shield_rounded : Icons.shield_outlined,
                    color: Colors.white, size: 36),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  context.tr(on ? 'shield.on' : 'shield.off'),
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: fg, height: 1.1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(context.tr(on ? 'shield.on_sub' : 'shield.off_sub'),
              style: const TextStyle(fontSize: 16, height: 1.4)),
          if (!on) ...[
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: C.ink),
              onPressed: Native.openAccessibilitySettings,
              child: Text(context.tr('shield.turn_on')),
            ),
            const SizedBox(height: 12),
            Text(context.tr('shield.steps'),
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.4)),
            const SizedBox(height: 6),
            Text(context.tr('shield.restricted'),
                style: const TextStyle(fontSize: 14, color: C.inkSoft, height: 1.4)),
            const SizedBox(height: 6),
            TextButton(
              onPressed: Native.openAppSettings,
              child: Text(context.tr('shield.restricted_btn')),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final int n;
  final String label;
  const _Stat(this.n, this.label);

  @override
  Widget build(BuildContext context) {
    return Tile(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      child: Column(
        children: [
          Text('$n', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: C.inkSoft, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _Quick extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Quick({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tile(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      child: Row(
        children: [
          Icon(icon, color: C.green),
          const SizedBox(width: 10),
          Expanded(
            child: Text(label,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, height: 1.2)),
          ),
        ],
      ),
    );
  }
}

class _DetectionTile extends StatefulWidget {
  final Detection d;
  const _DetectionTile(this.d);

  @override
  State<_DetectionTile> createState() => _DetectionTileState();
}

class _DetectionTileState extends State<_DetectionTile> {
  bool open = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final p = paletteFor(d.level);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Tile(
        onTap: () => setState(() => open = !open),
        border: p.fg.withValues(alpha: 0.35),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: p.bg, borderRadius: BorderRadius.circular(14)),
                child: Icon(iconForType(d.type), color: p.fg),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.typeName(d.type),
                        style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text('${d.appName} · ${timeAgo(d.time)}',
                        style: const TextStyle(color: C.inkSoft, fontSize: 14)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: p.bg, borderRadius: BorderRadius.circular(20)),
                child: Text(
                  context.tr(d.level == Level.high ? 'shield.high' : 'shield.sus'),
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: p.fg),
                ),
              ),
            ]),
            if (open && d.reasons.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final r in d.reasons)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('•  $r', style: const TextStyle(fontSize: 14.5, height: 1.4)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
