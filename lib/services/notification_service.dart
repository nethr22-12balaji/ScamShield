import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Calm, non-alarming notifications. Used sparingly only for high-risk events.
class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    try {
      const init = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _plugin.initialize(init);
      _ready = true;
    } catch (e) {
      debugPrint('NotificationService init skipped: $e');
    }
  }

  static Future<void> show({
    required String title,
    required String body,
  }) async {
    if (!_ready) return;
    try {
      await _plugin.show(
        DateTime.now().millisecondsSinceEpoch.remainder(1 << 30),
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'scamshield_calm',
            'ScamShield Calm Alerts',
            channelDescription:
                'Privacy-first behavioral threat intelligence alerts',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            playSound: false,
            enableVibration: false,
          ),
          iOS: DarwinNotificationDetails(presentSound: false),
        ),
      );
    } catch (e) {
      debugPrint('NotificationService show skipped: $e');
    }
  }
}
