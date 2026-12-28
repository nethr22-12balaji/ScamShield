import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Emergency flows: the hour after a scam call matters most.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        PageTitle(context.tr('help.title'), subtitle: context.tr('help.sub')),
        const SizedBox(height: 18),
        _Entry(
          icon: Icons.local_police_rounded,
          color: C.red,
          title: context.tr('help.threat'),
          sub: context.tr('help.threat_sub'),
          flow: const _Flow(
            kind: _Kind.threat,
            stepKeys: ['help.t1', 'help.t2', 'help.t3', 'help.t4', 'help.t5'],
          ),
        ),
        _Entry(
          icon: Icons.timer_rounded,
          color: C.saffron,
          title: context.tr('help.paid'),
          sub: context.tr('help.paid_sub'),
          flow: const _Flow(
            kind: _Kind.paid,
            stepKeys: ['help.p1', 'help.p2', 'help.p3', 'help.p4', 'help.p5'],
          ),
        ),
        _Entry(
          icon: Icons.bug_report_rounded,
          color: C.green,
          title: context.tr('help.clicked'),
          sub: context.tr('help.clicked_sub'),
          flow: const _Flow(
            kind: _Kind.clicked,
            stepKeys: ['help.c1', 'help.c2', 'help.c3', 'help.c4', 'help.c5'],
          ),
        ),
        const SizedBox(height: 6),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: C.red),
          onPressed: () => launchUrl(Uri.parse('tel:1930')),
          icon: const Icon(Icons.call_rounded),
          label: Text(context.tr('help.call')),
        ),
      ],
    );
  }
}

class _Entry extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String sub;
  final Widget flow;
  const _Entry({
    required this.icon,
    required this.color,
    required this.title,
    required this.sub,
    required this.flow,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Tile(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => flow)),
        border: color,
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w900, height: 1.2)),
                  const SizedBox(height: 4),
                  Text(sub, style: const TextStyle(fontSize: 14, color: C.inkSoft, height: 1.3)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}

enum _Kind { threat, paid, clicked }

class _Flow extends StatelessWidget {
  final _Kind kind;
  final List<String> stepKeys;
  const _Flow({required this.kind, required this.stepKeys});

  @override
  Widget build(BuildContext context) {
    final color = switch (kind) {
      _Kind.threat => C.red,
      _Kind.paid => C.saffron,
      _Kind.clicked => C.green,
    };
    final title = context.tr(switch (kind) {
      _Kind.threat => 'help.threat',
      _Kind.paid => 'help.paid',
      _Kind.clicked => 'help.clicked',
    });
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.15)),
          const SizedBox(height: 16),
          if (kind == _Kind.paid) ...[
            Tile(
              color: C.amberSoft,
              border: C.amber,
              child: Row(children: [
                const Icon(Icons.timer_rounded),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(context.tr('help.p0'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, height: 1.35)),
                ),
              ]),
            ),
            const SizedBox(height: 18),
          ],
          for (var i = 0; i < stepKeys.length; i++) NumberedStep(i + 1, context.tr(stepKeys[i]), color: color),
          const SizedBox(height: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: C.red),
            onPressed: () => launchUrl(Uri.parse('tel:1930')),
            icon: const Icon(Icons.call_rounded),
            label: Text(context.tr('help.call')),
          ),
          if (kind == _Kind.paid) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: context.tr('help.script')));
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(context.tr('help.copied'))));
                }
              },
              icon: const Icon(Icons.copy_rounded),
              label: Text(context.tr('help.copy_script')),
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () =>
                launchUrl(Uri.parse('https://cybercrime.gov.in'), mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.open_in_new_rounded),
            label: Text(context.tr('help.report')),
          ),
        ],
      ),
    );
  }
}
