import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../native.dart';

/// App-wide state: language, first-run consent, protection status, detection log.
class AppState extends ChangeNotifier with WidgetsBindingObserver {
  String lang = 'en';
  bool onboarded = false;
  bool protectionOn = false;
  bool communityOn = false; // opt-in: hashed lookups + reports
  bool aiOn = false; // opt-in: redacted text to the AI explainer
  List<Detection> detections = const [];
  Timer? _timer;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    lang = p.getString('lang') ?? 'en';
    onboarded = p.getBool('onboarded') ?? false;
    communityOn = p.getBool('community_on') ?? false;
    aiOn = p.getBool('ai_on') ?? false;
    await refresh();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  Future<void> refresh() async {
    final on = await Native.isProtectionOn();
    final d = await Native.detections();
    final changed = on != protectionOn || d.length != detections.length;
    protectionOn = on;
    detections = d;
    if (changed) notifyListeners();
  }

  Future<void> setLang(String l) async {
    lang = l;
    final p = await SharedPreferences.getInstance();
    await p.setString('lang', l); // the Kotlin warning banner reads this too
    notifyListeners();
  }

  Future<void> setCommunity(bool v) async {
    communityOn = v;
    (await SharedPreferences.getInstance()).setBool('community_on', v);
    notifyListeners();
  }

  Future<void> setAi(bool v) async {
    aiOn = v;
    (await SharedPreferences.getInstance()).setBool('ai_on', v);
    notifyListeners();
  }

  Future<void> finishOnboarding() async {
    onboarded = true;
    final p = await SharedPreferences.getInstance();
    await p.setBool('onboarded', true);
    notifyListeners();
  }

  Future<void> clearHistory() async {
    await Native.clearDetections();
    await refresh();
    notifyListeners();
  }

  int get today {
    final n = DateTime.now();
    return detections
        .where((d) => d.time.year == n.year && d.time.month == n.month && d.time.day == n.day)
        .length;
  }

  int get thisWeek {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return detections.where((d) => d.time.isAfter(cutoff)).length;
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
