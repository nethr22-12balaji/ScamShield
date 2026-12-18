import 'package:flutter/services.dart';

/// Bridge for communicating with the native Android AccessibilityService layer.
class AccessibilityService {
  static const _channel = MethodChannel('scamshield/screen_scanner');
  static const _eventChannel = EventChannel('scamshield/threat_events');

  /// Stream of incoming live threat events from the Accessibility Service
  static Stream<dynamic> get threatStream => _eventChannel.receiveBroadcastStream();

  /// Opens Android Accessibility Settings so the user can enable the service.
  /// Also triggers overlay permission request if not granted.
  static Future<void> startScanner() async {
    await _channel.invokeMethod('startScanner');
  }

  /// Opens Accessibility Settings so the user can disable the service.
  static Future<void> stopScanner() async {
    await _channel.invokeMethod('stopScanner');
  }

  /// Returns true if ScamShield is currently enabled in Accessibility Services.
  static Future<bool> isAccessibilityEnabled() async {
    try {
      final result = await _channel.invokeMethod<bool>('isAccessibilityEnabled');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Returns true if the SYSTEM_ALERT_WINDOW (overlay) permission is granted.
  static Future<bool> hasOverlayPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>('hasOverlayPermission');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Analyses [text] with the on-device scam engine (nothing leaves the phone).
  static Future<ScamVerdict> analyze(String text) async {
    final raw = await _channel.invokeMapMethod<String, dynamic>(
        'analyzeText', {'text': text});
    return ScamVerdict.fromMap(raw ?? const {});
  }

  /// Text shared into the app through the Android Share sheet, if any.
  static Future<String?> takeSharedText() =>
      _channel.invokeMethod<String>('getSharedText');

  /// Called when text is shared while the app is already open.
  static void onSharedText(void Function(String text) handler) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'sharedText' && call.arguments is String) {
        handler(call.arguments as String);
      }
    });
  }
}

class ScamVerdict {
  final String level; // SAFE | SUSPICIOUS | HIGH_RISK
  final int score;
  final String type;
  final List<String> reasons;

  const ScamVerdict({
    required this.level,
    required this.score,
    required this.type,
    required this.reasons,
  });

  factory ScamVerdict.fromMap(Map<String, dynamic> m) => ScamVerdict(
        level: (m['level'] as String?) ?? 'SAFE',
        score: (m['score'] as num?)?.toInt() ?? 0,
        type: (m['type'] as String?) ?? 'None',
        reasons: List<String>.from(m['reasons'] ?? const []),
      );

  bool get isSafe => level == 'SAFE';
  bool get isHigh => level == 'HIGH_RISK';
}
