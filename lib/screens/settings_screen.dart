import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../cloud.dart';
import '../l10n.dart';
import '../native.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settings.title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _h(context.tr('settings.language')),
          for (final e in languages.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Tile(
                onTap: () => s.setLang(e.key),
                border: s.lang == e.key ? C.green : C.line,
                color: s.lang == e.key ? C.greenSoft : C.card,
                child: Row(children: [
                  Expanded(child: Text(e.value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                  if (s.lang == e.key) const Icon(Icons.check_circle_rounded, color: C.green),
                ]),
              ),
            ),
          const SizedBox(height: 18),
          _h(context.tr('settings.protection')),
          Tile(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(s.protectionOn ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                      color: s.protectionOn ? C.green : C.saffron),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(context.tr(s.protectionOn ? 'shield.on' : 'shield.off'),
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  ),
                ]),
                const SizedBox(height: 12),
                OutlinedButton(
                    onPressed: Native.openAccessibilitySettings,
                    child: Text(context.tr('settings.open_acc'))),
                const SizedBox(height: 10),
                OutlinedButton(
                    onPressed: Native.openAppSettings,
                    child: Text(context.tr('shield.restricted_btn'))),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _h(context.tr('settings.privacy')),
          Tile(
            child: Column(
              children: [
                for (final k in ['settings.p1', 'settings.p2', 'settings.p3'])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.lock_rounded, size: 20, color: C.green),
                        const SizedBox(width: 10),
                        Expanded(child: Text(context.tr(k), style: const TextStyle(fontSize: 15.5, height: 1.4))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _h(context.tr('online.title')),
          Tile(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Column(children: [
              SwitchListTile(
                value: s.communityOn && Cloud.configured,
                onChanged: Cloud.configured ? s.setCommunity : null,
                activeColor: C.green,
                title: Text(context.tr('online.community'),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                subtitle: Text(
                    Cloud.configured ? context.tr('online.community_sub') : context.tr('online.not_configured'),
                    style: const TextStyle(height: 1.35)),
              ),
              const Divider(color: C.line),
              SwitchListTile(
                value: s.aiOn && Cloud.configured,
                onChanged: Cloud.configured ? s.setAi : null,
                activeColor: C.green,
                title: Text(context.tr('online.ai'),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                subtitle: Text(
                    Cloud.configured ? context.tr('online.ai_sub') : context.tr('online.not_configured'),
                    style: const TextStyle(height: 1.35)),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              await s.clearHistory();
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(context.tr('settings.cleared'))));
              }
            },
            icon: const Icon(Icons.delete_outline_rounded),
            label: Text(context.tr('settings.clear')),
          ),
        ],
      ),
    );
  }

  Widget _h(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(t, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
      );
}
