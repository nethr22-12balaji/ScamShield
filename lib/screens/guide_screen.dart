import 'package:flutter/material.dart';

import '../l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Playbooks: know the script, don't fall for it.
class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  static const _items = <(String, IconData, Color)>[
    ('collect', Icons.currency_rupee_rounded, C.red),
    ('arrest', Icons.local_police_rounded, C.red),
    ('kyc', Icons.badge_rounded, C.saffron),
    ('apk', Icons.android_rounded, C.saffron),
    ('job', Icons.card_giftcard_rounded, C.green),
    ('bill', Icons.bolt_rounded, C.green),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        PageTitle(context.tr('guide.title'), subtitle: context.tr('guide.sub')),
        const SizedBox(height: 18),
        for (final (key, icon, color) in _items)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Tile(
              padding: EdgeInsets.zero,
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  leading: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
                    child: Icon(icon, color: color),
                  ),
                  title: Text(context.tr('guide.$key'),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label(context.tr('guide.how')),
                    Text(context.tr('guide.$key.how'), style: const TextStyle(fontSize: 15.5, height: 1.45)),
                    const SizedBox(height: 14),
                    _label(context.tr('guide.do'), color: C.green),
                    Text(context.tr('guide.$key.do'),
                        style: const TextStyle(fontSize: 15.5, height: 1.45, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _label(String s, {Color color = C.red}) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(s.toUpperCase(),
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: color, letterSpacing: 0.8)),
      );
}
