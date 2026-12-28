import 'dart:convert';

import 'package:flutter/services.dart';

/// Bridge to the Kotlin side: the scam engine, UPI guard and the detection log.
/// Everything is analysed on the device.
class Native {
  static const _ch = MethodChannel('scamshield/native');

  static Future<void> openAccessibilitySettings() =>
      _ch.invokeMethod('openAccessibilitySettings');
  static Future<void> openAppSettings() => _ch.invokeMethod('openAppSettings');

  static Future<bool> isProtectionOn() async {
    try {
      return await _ch.invokeMethod<bool>('isAccessibilityEnabled') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<TextVerdict> analyzeText(String text) async {
    final m = await _ch.invokeMapMethod<String, dynamic>('analyzeText', {'text': text});
    return TextVerdict.fromMap(m ?? const {});
  }

  static Future<PayResult> checkPayee(String payload, {required bool receiving}) async {
    final m = await _ch.invokeMapMethod<String, dynamic>(
        'checkPayee', {'payload': payload, 'receiving': receiving});
    return PayResult.fromMap(m ?? const {});
  }

  static Future<String> redact(String text) async =>
      await _ch.invokeMethod<String>('redact', {'text': text}) ?? '';

  static Future<List<Ident>> identifiers(String text) async {
    final raw = await _ch.invokeListMethod<dynamic>('identifiers', {'text': text}) ?? const [];
    return raw.map((e) => Ident((e as Map)['kind'] as String, e['value'] as String)).toList();
  }

  static Future<List<Detection>> detections() async {
    try {
      final raw = await _ch.invokeMethod<String>('getDetections') ?? '[]';
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => Detection.fromJson(e as Map<String, dynamic>))
          .toList()
          .reversed
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> clearDetections() => _ch.invokeMethod('clearDetections');

  static Future<String?> takeSharedText() => _ch.invokeMethod<String>('getSharedText');

  static void onSharedText(void Function(String) handler) {
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'sharedText' && call.arguments is String) {
        handler(call.arguments as String);
      }
    });
  }
}

class Ident {
  final String kind; // phone | upi | url
  final String value;
  const Ident(this.kind, this.value);
}

enum Level { safe, suspicious, high }

Level levelFrom(String? s) =>
    s == 'HIGH_RISK' ? Level.high : (s == 'SUSPICIOUS' ? Level.suspicious : Level.safe);

class TextVerdict {
  final Level level;
  final String type;
  final List<String> reasons;
  const TextVerdict(this.level, this.type, this.reasons);
  factory TextVerdict.fromMap(Map<String, dynamic> m) => TextVerdict(
        levelFrom(m['level'] as String?),
        (m['type'] as String?) ?? 'None',
        List<String>.from(m['reasons'] ?? const []),
      );
}

class PayCheck {
  final bool ok;
  final String text;
  const PayCheck(this.ok, this.text);
}

class PayResult {
  final Level level;
  final String headline;
  final String? name;
  final String? vpa;
  final String? amount;
  final List<PayCheck> checks;
  const PayResult(this.level, this.headline, this.name, this.vpa, this.amount, this.checks);
  factory PayResult.fromMap(Map<String, dynamic> m) => PayResult(
        levelFrom(m['level'] as String?),
        (m['headline'] as String?) ?? '',
        m['name'] as String?,
        m['vpa'] as String?,
        m['amount'] as String?,
        ((m['checks'] as List?) ?? const [])
            .map((e) => PayCheck((e as Map)['ok'] == true, e['text'] as String))
            .toList(),
      );
}

class Detection {
  final DateTime time;
  final Level level;
  final String type;
  final String app;
  final List<String> reasons;
  const Detection(this.time, this.level, this.type, this.app, this.reasons);
  factory Detection.fromJson(Map<String, dynamic> j) => Detection(
        DateTime.fromMillisecondsSinceEpoch((j['t'] as num).toInt()),
        levelFrom(j['level'] as String?),
        (j['type'] as String?) ?? 'None',
        (j['app'] as String?) ?? '',
        List<String>.from(j['reasons'] ?? const []),
      );

  String get appName {
    const names = {
      'com.whatsapp': 'WhatsApp',
      'com.whatsapp.w4b': 'WhatsApp Business',
      'org.telegram.messenger': 'Telegram',
      'com.google.android.apps.messaging': 'Messages',
      'com.samsung.android.messaging': 'Messages',
      'com.android.chrome': 'Chrome',
      'com.google.android.apps.nbu.paisa.user': 'Google Pay',
      'com.phonepe.app': 'PhonePe',
      'net.one97.paytm': 'Paytm',
      'in.org.npci.upiapp': 'BHIM',
      'com.instagram.android': 'Instagram',
      'com.facebook.katana': 'Facebook',
      'com.facebook.orca': 'Messenger',
      'com.truecaller': 'Truecaller',
    };
    return names[app] ?? app.split('.').last;
  }
}
