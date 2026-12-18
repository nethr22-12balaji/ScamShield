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
}
