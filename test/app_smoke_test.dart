import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:scamshield/screens/home_shell.dart';
import 'package:scamshield/screens/onboarding_screen.dart';
import 'package:scamshield/state/app_state.dart';
import 'package:scamshield/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _ch = MethodChannel('scamshield/native');

void _mockNative({bool protection = true, String log = '[]'}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_ch, (call) async {
    switch (call.method) {
      case 'isAccessibilityEnabled':
        return protection;
      case 'getDetections':
        return log;
      case 'checkPayee':
        final receiving = (call.arguments as Map)['receiving'] == true;
        return {
          'level': receiving ? 'HIGH_RISK' : 'SAFE',
          'headline': 'STOP: test headline',
          'name': 'Ravi',
          'vpa': '9876543210@ybl',
          'amount': '100',
          'checks': [
            {'ok': true, 'text': 'Valid UPI ID format'},
            {'ok': false, 'text': 'Bad thing'},
          ],
        };
      case 'analyzeText':
        return {'level': 'HIGH_RISK', 'score': 80, 'type': 'Fake KYC / account block', 'reasons': ['r1']};
      case 'getSharedText':
        return null;
    }
    return null;
  });
}

Widget _app(AppState s, Widget home) => ChangeNotifierProvider.value(
      value: s,
      child: MaterialApp(theme: buildTheme(), home: home),
    );

void _tall(WidgetTester t) {
  t.view.physicalSize = const Size(1200, 4200); // 400 x 1400 logical: nothing lazily skipped
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('onboarding shows disclosure and language chips', (t) async {
    _tall(t);
    _mockNative();
    final s = AppState();
    await t.pumpWidget(_app(s, const OnboardingScreen()));
    expect(find.text('Before you continue'), findsOneWidget);
    await t.tap(find.text('हिन्दी'));
    await t.pump();
    expect(find.text('आगे बढ़ने से पहले'), findsOneWidget);
    expect(s.lang, 'hi');
  });

  testWidgets('shield shows OFF state with turn-on button', (t) async {
    _tall(t);
    _mockNative(protection: false);
    final s = AppState();
    await s.refresh();
    await t.pumpWidget(_app(s, const HomeShell()));
    expect(find.text('Protection is OFF'), findsOneWidget);
    expect(find.text('Turn on protection'), findsOneWidget);
  });

  testWidgets('shield lists a detection', (t) async {
    _tall(t);
    final now = DateTime.now().millisecondsSinceEpoch;
    _mockNative(
        log: '[{"t":$now,"level":"HIGH_RISK","type":"UPI collect-request / refund trick","app":"com.whatsapp","reasons":["why"]}]');
    final s = AppState();
    await s.refresh();
    await t.pumpWidget(_app(s, const HomeShell()));
    expect(find.text('You are protected'), findsOneWidget);
    expect(find.text('UPI request / refund trick'), findsOneWidget);
    expect(find.textContaining('WhatsApp'), findsOneWidget);
  });

  testWidgets('pay check: receiving mode explains and flags', (t) async {
    _tall(t);
    _mockNative();
    final s = AppState();
    await s.refresh();
    await t.pumpWidget(_app(s, const HomeShell()));
    await t.tap(find.text('Pay Check'));
    await t.pumpAndSettle();
    await t.tap(find.text("I'm receiving money"));
    await t.pump();
    expect(find.textContaining('never needs a QR scan'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'upi://pay?pa=9876543210@ybl');
    await t.tap(find.text('Check'));
    await t.pumpAndSettle();
    expect(find.text("Don't pay"), findsOneWidget);
    expect(find.text('Valid UPI ID format'), findsOneWidget);
  });

  testWidgets('help flows and guide render in Tamil', (t) async {
    _tall(t);
    _mockNative();
    final s = AppState()..lang = 'ta';
    await s.refresh();
    await t.pumpWidget(_app(s, const HomeShell()));
    await t.tap(find.text('உதவி'));
    await t.pumpAndSettle();
    expect(find.text('இப்போதே உதவி'), findsOneWidget);
    await t.tap(find.text('நான் பணம் அனுப்பிவிட்டேன் அல்லது OTP சொல்லிவிட்டேன்'));
    await t.pumpAndSettle();
    expect(find.text('இப்போதே 1930 அழை'), findsOneWidget);
    expect(find.text('வங்கிக்கான செய்தியை நகலெடு'), findsOneWidget);
  });

  testWidgets('guide expands a playbook', (t) async {
    _tall(t);
    _mockNative();
    final s = AppState();
    await s.refresh();
    await t.pumpWidget(_app(s, const HomeShell()));
    await t.tap(find.text('Scam Guide'));
    await t.pumpAndSettle();
    await t.tap(find.text('"Digital arrest"'));
    await t.pumpAndSettle();
    expect(find.textContaining('Hang up. No agency does this'), findsOneWidget);
  });
}
