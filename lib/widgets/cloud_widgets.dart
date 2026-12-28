import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../cloud.dart';
import '../l10n.dart';
import '../native.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// "Reported by N people", from hashed community lookups. Hidden unless the user opted in.
class CommunityBadge extends StatelessWidget {
  final String kind;
  final String value;
  const CommunityBadge({super.key, required this.kind, required this.value});

  @override
  Widget build(BuildContext context) {
    final on = context.select<AppState, bool>((s) => s.communityOn);
    if (!on || !Cloud.configured) return const SizedBox.shrink();
    return FutureBuilder<CommunityHit?>(
      future: Cloud.lookup(kind, value),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2));
        }
        final hit = snap.data;
        if (hit == null) return const SizedBox.shrink();
        final n = hit.reporters;
        final color = n >= 3 ? C.red : (n > 0 ? const Color(0xFF8A5A00) : C.inkSoft);
        return Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(n > 0 ? Icons.groups_rounded : Icons.group_outlined, size: 18, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              n > 0
                  ? context.tr('comm.reported').replaceAll('{n}', '$n')
                  : context.tr('comm.none'),
              style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 14),
            ),
          ),
        ]);
      },
    );
  }
}

class ReportButton extends StatelessWidget {
  final String kind;
  final String value;
  const ReportButton({super.key, required this.kind, required this.value});

  @override
  Widget build(BuildContext context) {
    final on = context.select<AppState, bool>((s) => s.communityOn);
    if (!on || !Cloud.configured) return const SizedBox.shrink();
    return TextButton.icon(
      onPressed: () => _report(context),
      icon: const Icon(Icons.flag_rounded, color: C.red),
      label: Text(context.tr('comm.report'), style: const TextStyle(color: C.red, fontWeight: FontWeight.w800)),
    );
  }

  Future<void> _report(BuildContext context) async {
    final cat = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Text(ctx.tr('comm.report_title'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(color: C.inkSoft)),
            const SizedBox(height: 12),
            for (final c in reportCategories)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(ctx.tr('cat.$c'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.pop(ctx, c),
              ),
          ],
        ),
      ),
    );
    if (cat == null) return;
    final ok = await Cloud.report(kind, value, cat);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.tr(ok ? 'comm.thanks' : 'comm.failed'))),
    );
  }
}

/// "Explain in my language": redacts on the phone, shows exactly what will be sent, then asks the AI.
class ExplainButton extends StatelessWidget {
  final String text;
  final String type;
  final List<String> reasons;
  const ExplainButton({super.key, required this.text, required this.type, required this.reasons});

  @override
  Widget build(BuildContext context) {
    final on = context.select<AppState, bool>((s) => s.aiOn);
    if (!on || !Cloud.configured) return const SizedBox.shrink();
    return OutlinedButton.icon(
      onPressed: () async {
        final redacted = await Native.redact(text);
        if (!context.mounted) return;
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => _ExplainSheet(redacted: redacted, type: type, reasons: reasons),
        );
      },
      icon: const Icon(Icons.translate_rounded),
      label: Text(context.tr('ai.explain')),
    );
  }
}

class _ExplainSheet extends StatefulWidget {
  final String redacted;
  final String type;
  final List<String> reasons;
  const _ExplainSheet({required this.redacted, required this.type, required this.reasons});

  @override
  State<_ExplainSheet> createState() => _ExplainSheetState();
}

class _ExplainSheetState extends State<_ExplainSheet> {
  late String _lang = context.read<AppState>().lang;
  bool _loading = false;
  bool _failed = false;
  Explanation? _result;

  static const _choices = {
    'en': 'English',
    'hi': 'हिन्दी',
    'ta': 'தமிழ்',
    'tanglish': 'Tanglish',
    'hinglish': 'Hinglish',
  };

  Future<void> _send() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    final r = await Cloud.explain(
        redactedText: widget.redacted, lang: _lang, type: widget.type, reasons: widget.reasons);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _result = r;
      _failed = r == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('ai.explain'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final e in _choices.entries)
                  ChoiceChip(
                    label: Text(e.value, style: const TextStyle(fontWeight: FontWeight.w700)),
                    selected: _lang == e.key,
                    selectedColor: C.greenSoft,
                    onSelected: (_) => setState(() => _lang = e.key),
                  ),
              ]),
              const SizedBox(height: 16),
              if (_result == null) ...[
                Text(context.tr('ai.preview_title'), style: const TextStyle(fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text(context.tr('ai.preview_sub'), style: const TextStyle(color: C.inkSoft, height: 1.35)),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: C.paper,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: C.line, width: 1.4),
                  ),
                  child: Text(widget.redacted, style: const TextStyle(fontSize: 15, height: 1.4)),
                ),
                const SizedBox(height: 14),
                if (_failed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(context.tr('ai.failed'), style: const TextStyle(color: C.red)),
                  ),
                FilledButton(
                  onPressed: _loading ? null : _send,
                  child: _loading
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                      : Text(context.tr('ai.send')),
                ),
              ] else ...[
                Text(_result!.summary, style: const TextStyle(fontSize: 17, height: 1.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 14),
                for (var i = 0; i < _result!.steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${i + 1}.  ', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                      Expanded(child: Text(_result!.steps[i], style: const TextStyle(fontSize: 16, height: 1.4))),
                    ]),
                  ),
                const SizedBox(height: 8),
                Text(context.tr('ai.disclaimer'), style: const TextStyle(color: C.inkSoft, fontSize: 13)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
