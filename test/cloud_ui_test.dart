// Run with: flutter test test/cloud_ui_test.dart --dart-define=SUPABASE_URL=http://127.0.0.1:9 --dart-define=SUPABASE_ANON_KEY=test
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:scamshield/cloud.dart';
import 'package:scamshield/screens/check_message_screen.dart';
import 'package:scamshield/screens/settings_screen.dart';
import 'package:scamshield/state/app_state.dart';
import 'package:scamshield/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _ch = MethodChannel('scamshield/native');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_ch, (call) async {
      switch (call.method) {
        case 'isAccessibilityEnabled':
          return true;
        case 'getDetections':
          return '[]';
        case 'analyzeText':
          return {'level': 'HIGH_RISK', 'score': 80, 'type': 'OTP / PIN theft', 'reasons': ['Asks for OTP']};
        case 'identifiers':
          return [
            {'kind': 'phone', 'value': '9876543210'}
          ];
        case 'redact':
          return 'Call [PHONE] and share OTP [CODE]';
      }
      return null;
    });
  });

  Widget app(AppState s, Widget home) =>
      ChangeNotifierProvider.value(value: s, child: MaterialApp(theme: buildTheme(), home: home));

  void tall(WidgetTester t) {
    t.view.physicalSize = const Size(1200, 4200);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  test('build is configured for this test', () => expect(Cloud.configured, isTrue));

  test('identifier hash is stable and case-insensitive', () {
    expect(Cloud.identHash('upi', 'Ravi@OKAXIS'), Cloud.identHash('upi', 'ravi@okaxis'));
    expect(Cloud.identHash('upi', 'a@b'), isNot(Cloud.identHash('phone', 'a@b')));
    expect(Cloud.identHash('upi', 'a@b').length, 64);
  });

  testWidgets('online features are off by default and toggle on', (t) async {
    tall(t);
    final s = AppState();
    await t.pumpWidget(app(s, const SettingsScreen()));
    expect(s.communityOn, isFalse);
    expect(s.aiOn, isFalse);
    for (final label in ['Community scam reports', 'Explain in my language (AI)']) {
      await t.ensureVisible(find.text(label));
      await t.pumpAndSettle();
      await t.tap(find.text(label));
      await t.pump();
    }
    expect(s.communityOn, isTrue);
    expect(s.aiOn, isTrue);
  });

  testWidgets('explain is hidden when AI is off, and previews redacted text when on', (t) async {
    tall(t);
    final s = AppState();
    await t.pumpWidget(app(s, const CheckMessageScreen()));
    await t.enterText(find.byType(TextField), 'Call 9876543210 and share OTP 482913');
    await t.tap(find.text('Check'));
    await t.pumpAndSettle();
    expect(find.text('Explain in my language'), findsNothing);
    expect(find.text('Report as scam'), findsNothing);

    await s.setAi(true);
    await s.setCommunity(true);
    await t.pumpAndSettle();
    expect(find.text('Report as scam'), findsOneWidget);
    await t.tap(find.text('Explain in my language'));
    await t.pumpAndSettle();
    expect(find.text('This is exactly what will be sent'), findsOneWidget);
    expect(find.text('Call [PHONE] and share OTP [CODE]'), findsOneWidget);
    expect(find.text('Tanglish'), findsOneWidget);
    expect(find.text('Hinglish'), findsOneWidget);
    // the raw number must not appear anywhere in the sheet that is sent
    expect(find.descendant(of: find.byType(BottomSheet), matching: find.textContaining('9876543210')), findsNothing);
  });
}
