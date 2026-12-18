import 'package:flutter/material.dart';

import '../screens/check_message_screen.dart';
import '../screens/consent_settings_screen.dart';
import '../screens/home_dashboard.dart';
import '../screens/privacy_scan_screen.dart';
import '../theme/app_theme.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const _screens = <Widget>[
    HomeDashboard(),
    PrivacyScanScreen(),
    ConsentSettingsScreen(),
    CheckMessageScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        backgroundColor: AppColors.bgDeep,
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.notifications_none_rounded),
            selectedIcon: Icon(Icons.notifications_rounded),
            label: 'Protection',
          ),
          NavigationDestination(
            icon: Icon(Icons.image_search),
            selectedIcon: Icon(Icons.image_search),
            label: 'Privacy',
          ),
          NavigationDestination(
            icon: Icon(Icons.shield_outlined),
            selectedIcon: Icon(Icons.shield_rounded),
            label: 'Consent',
          ),
          NavigationDestination(
            icon: Icon(Icons.edit_note_rounded),
            selectedIcon: Icon(Icons.edit_note_rounded),
            label: 'Manual',
          ),
        ],
      ),
    );
  }
}
