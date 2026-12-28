import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';
import '../native.dart';
import '../theme.dart';
import '../widgets/cloud_widgets.dart';
import '../widgets/common.dart';

/// Paste or share a message to check it. A fallback for anything the screen reader can't see.
class CheckMessageScreen extends StatefulWidget {
  const CheckMessageScreen({super.key});

  @override
  State<CheckMessageScreen> createState() => _CheckMessageScreenState();
}

class _CheckMessageScreenState extends State<CheckMessageScreen> {
  final _c = TextEditingController();
  TextVerdict? _v;
  List<Ident> _ids = const [];
  String _checked = '';

  @override
  void initState() {
    super.initState();
    Native.onSharedText(_receive);
    Native.takeSharedText().then((t) {
      if (t != null && t.trim().isNotEmpty) _receive(t);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _receive(String t) {
    if (!mounted) return;
    _c.text = t;
    _check();
  }

  Future<void> _check() async {
    if (_c.text.trim().isEmpty) return;
    final text = _c.text;
    final v = await Native.analyzeText(text);
    final ids = await Native.identifiers(text);
    if (mounted) {
      setState(() {
        _v = v;
        _ids = ids;
        _checked = text;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          PageTitle(context.tr('msg.title'), subtitle: context.tr('msg.sub')),
          const SizedBox(height: 16),
          TextField(
            controller: _c,
            minLines: 5,
            maxLines: 10,
            decoration: InputDecoration(hintText: context.tr('msg.hint')),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final d = await Clipboard.getData(Clipboard.kTextPlain);
                  if (d?.text != null) _receive(d!.text!);
                },
                child: Text(context.tr('msg.paste')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: FilledButton(onPressed: _check, child: Text(context.tr('msg.check')))),
          ]),
          if (_v != null) ...[
            const SizedBox(height: 20),
            _Verdict(_v!),
            if (_v!.level != Level.safe) ...[
              const SizedBox(height: 12),
              ExplainButton(text: _checked, type: _v!.type, reasons: _v!.reasons),
            ],
            if (_ids.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(context.tr('msg.ids'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              for (final id in _ids)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Tile(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(
                              id.kind == 'phone'
                                  ? Icons.call_rounded
                                  : id.kind == 'upi'
                                      ? Icons.currency_rupee_rounded
                                      : Icons.link_rounded,
                              size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(id.value,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          ),
                        ]),
                        const SizedBox(height: 6),
                        CommunityBadge(kind: id.kind, value: id.value),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ReportButton(kind: id.kind, value: id.value),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }
}

class _Verdict extends StatelessWidget {
  final TextVerdict v;
  const _Verdict(this.v);

  @override
  Widget build(BuildContext context) {
    final p = paletteFor(v.level);
    final head = context.tr(switch (v.level) {
      Level.high => 'msg.high_h',
      Level.suspicious => 'msg.sus_h',
      Level.safe => 'msg.safe_h',
    });
    return Tile(
      color: p.bg,
      border: p.fg,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(p.icon, color: p.fg, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Text(head,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: p.fg)),
            ),
          ]),
          if (v.level == Level.safe) ...[
            const SizedBox(height: 10),
            Text(context.tr('msg.safe_note'), style: const TextStyle(fontSize: 15.5, height: 1.4)),
          ] else ...[
            const SizedBox(height: 6),
            Text(context.typeName(v.type),
                style: const TextStyle(fontSize: 15, color: C.inkSoft, fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            Text(context.tr('msg.why'), style: const TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            for (final r in v.reasons)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('•  $r', style: const TextStyle(fontSize: 15, height: 1.4)),
              ),
            const SizedBox(height: 12),
            Text(context.tr('msg.lost'),
                style: const TextStyle(fontSize: 14.5, color: C.inkSoft, height: 1.4)),
          ],
        ],
      ),
    );
  }
}
