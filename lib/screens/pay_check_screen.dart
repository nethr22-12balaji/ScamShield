import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';
import '../native.dart';
import '../theme.dart';
import '../widgets/cloud_widgets.dart';
import '../widgets/common.dart';
import 'scanner_page.dart';

/// "Scan before you pay": who would your money really go to?
class PayCheckScreen extends StatefulWidget {
  const PayCheckScreen({super.key});

  @override
  State<PayCheckScreen> createState() => _PayCheckScreenState();
}

class _PayCheckScreenState extends State<PayCheckScreen> {
  final _text = TextEditingController();
  bool _receiving = false;
  PayResult? _result;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _run(String payload) async {
    if (payload.trim().isEmpty) return;
    final r = await Native.checkPayee(payload, receiving: _receiving);
    if (!mounted) return;
    setState(() => _result = r);
  }

  Future<void> _scan() async {
    final code = await Navigator.push<String>(
        context, MaterialPageRoute(builder: (_) => const ScannerPage()));
    if (code == null) return;
    _text.text = code;
    _run(code);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        PageTitle(context.tr('pay.title'), subtitle: context.tr('pay.sub')),
        const SizedBox(height: 18),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            selectedBackgroundColor: _receiving ? C.redSoft : C.greenSoft,
            textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          segments: [
            ButtonSegment(value: false, label: Text(context.tr('pay.paying'))),
            ButtonSegment(value: true, label: Text(context.tr('pay.receiving'))),
          ],
          selected: {_receiving},
          onSelectionChanged: (v) => setState(() {
            _receiving = v.first;
            _result = null;
          }),
        ),
        if (_receiving) ...[
          const SizedBox(height: 12),
          Tile(
            color: C.redSoft,
            border: C.red,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.front_hand_rounded, color: C.red),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(context.tr('pay.recv_warn'),
                      style: const TextStyle(fontSize: 15.5, height: 1.45, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _scan,
          icon: const Icon(Icons.qr_code_scanner_rounded),
          label: Text(context.tr('pay.scan')),
        ),
        const SizedBox(height: 18),
        Text(context.tr('pay.paste'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        TextField(
          controller: _text,
          style: const TextStyle(fontSize: 16),
          decoration: InputDecoration(
            hintText: context.tr('pay.hint'),
            suffixIcon: IconButton(
              icon: const Icon(Icons.content_paste_rounded),
              onPressed: () async {
                final d = await Clipboard.getData(Clipboard.kTextPlain);
                if (d?.text != null) {
                  _text.text = d!.text!;
                  _run(d.text!);
                }
              },
            ),
          ),
          onSubmitted: _run,
        ),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: () => _run(_text.text), child: Text(context.tr('pay.check'))),
        if (_result != null) ...[
          const SizedBox(height: 20),
          _ResultCard(_result!),
        ],
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  final PayResult r;
  const _ResultCard(this.r);

  @override
  Widget build(BuildContext context) {
    final p = paletteFor(r.level);
    final title = context.tr(switch (r.level) {
      Level.high => 'pay.high_h',
      Level.suspicious => 'pay.sus_h',
      Level.safe => 'pay.safe_h',
    });
    return Tile(
      color: p.bg,
      border: p.fg,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(p.icon, color: p.fg, size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Text(title,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: p.fg)),
            ),
          ]),
          const SizedBox(height: 12),
          Text(r.level == Level.safe ? context.tr('pay.safe_note') : r.headline,
              style: const TextStyle(fontSize: 16.5, height: 1.45, fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          if (r.name != null) _kv(context.tr('pay.payee'), r.name!),
          if (r.vpa != null) _kv(context.tr('pay.upi_id'), r.vpa!),
          if (r.amount != null) _kv(context.tr('pay.amount'), '₹${r.amount}'),
          if (r.vpa != null) ...[
            const SizedBox(height: 8),
            CommunityBadge(kind: 'upi', value: r.vpa!),
          ],
          const Divider(height: 24, color: C.line),
          for (final c in r.checks)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(c.ok ? Icons.check_circle_rounded : Icons.cancel_rounded,
                      size: 20, color: c.ok ? C.green : C.red),
                  const SizedBox(width: 8),
                  Expanded(child: Text(c.text, style: const TextStyle(fontSize: 15, height: 1.35))),
                ],
              ),
            ),
          if (r.vpa != null)
            Align(alignment: Alignment.centerRight, child: ReportButton(kind: 'upi', value: r.vpa!)),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 92,
              child: Text(k, style: const TextStyle(color: C.inkSoft, fontSize: 14.5)),
            ),
            Expanded(child: Text(v, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
          ],
        ),
      );
}
