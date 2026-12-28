import 'package:flutter/material.dart';

import '../l10n.dart';
import 'guide_screen.dart';
import 'help_screen.dart';
import 'pay_check_screen.dart';
import 'shield_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _i = 0;

  void _go(int i) => setState(() => _i = i);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _i,
          children: [
            ShieldScreen(onGoTo: _go),
            const PayCheckScreen(),
            const HelpScreen(),
            const GuideScreen(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: _go,
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.shield_outlined),
              selectedIcon: const Icon(Icons.shield_rounded),
              label: context.tr('nav.shield')),
          NavigationDestination(
              icon: const Icon(Icons.qr_code_scanner_rounded),
              selectedIcon: const Icon(Icons.qr_code_scanner_rounded),
              label: context.tr('nav.pay')),
          NavigationDestination(
              icon: const Icon(Icons.sos_outlined),
              selectedIcon: const Icon(Icons.sos_rounded),
              label: context.tr('nav.help')),
          NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              selectedIcon: const Icon(Icons.menu_book_rounded),
              label: context.tr('nav.guide')),
        ],
      ),
    );
  }
}
