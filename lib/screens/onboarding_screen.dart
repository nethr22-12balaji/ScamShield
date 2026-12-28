import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(color: C.green, shape: BoxShape.circle),
                  child: const Icon(Icons.shield_rounded, color: Colors.white),
                ),
                const SizedBox(width: 10),
                const Text('ScamShield',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              ],
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              children: [
                for (final e in languages.entries)
                  ChoiceChip(
                    label: Text(e.value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    selected: state.lang == e.key,
                    selectedColor: C.greenSoft,
                    onSelected: (_) => state.setLang(e.key),
                  ),
              ],
            ),
            const SizedBox(height: 26),
            PageTitle(context.tr('onb.title'), subtitle: context.tr('onb.sub')),
            const SizedBox(height: 22),
            for (final k in ['onb.b1', 'onb.b2', 'onb.b3'])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle_rounded, color: C.green),
                    const SizedBox(width: 10),
                    Expanded(child: Text(context.tr(k), style: const TextStyle(fontSize: 16.5, height: 1.35))),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            Tile(
              color: C.amberSoft,
              border: C.amber,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.visibility_rounded),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(context.tr('onb.disclose_title'),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  Text(context.tr('onb.disclose'), style: const TextStyle(fontSize: 15.5, height: 1.45)),
                ],
              ),
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: () => context.read<AppState>().finishOnboarding(),
              child: Text(context.tr('onb.agree')),
            ),
          ],
        ),
      ),
    );
  }
}
