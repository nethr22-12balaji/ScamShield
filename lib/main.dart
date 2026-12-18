import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'navigation/app_router.dart';
import 'providers/settings_provider.dart';
import 'providers/threat_provider.dart';
import 'services/api_service.dart';
import 'services/notification_service.dart';
import 'services/realtime_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF050814),
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  await NotificationService.init();

  final settings = SettingsProvider();
  await settings.load();

  runApp(ScamShieldApp(settings: settings));
}

class ScamShieldApp extends StatelessWidget {
  final SettingsProvider settings;
  const ScamShieldApp({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider(
          create: (_) => ThreatProvider(ApiService(), RealtimeService()),
        ),
      ],
      child: MaterialApp.router(
        title: 'ScamShield',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        routerConfig: appRouter,
      ),
    );
  }
}
