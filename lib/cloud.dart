import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Optional online features. Both are OFF by default and only work in builds
/// given a Supabase project via --dart-define (see supabase/README.md).
class Cloud {
  static const _url = String.fromEnvironment('SUPABASE_URL');
  static const _key = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get configured => _url.isNotEmpty && _key.isNotEmpty;

  // Legacy anon keys are JWTs and also go in Authorization; new publishable keys
  // (sb_publishable_...) are not JWTs and must only be sent as `apikey`.
  static Map<String, String> get _headers => {
        'apikey': _key,
        if (_key.startsWith('eyJ')) 'Authorization': 'Bearer $_key',
        'Content-Type': 'application/json',
      };

  static String identHash(String kind, String value) =>
      sha256.convert(utf8.encode('scamshield:v1:$kind:${value.trim().toLowerCase()}')).toString();

  static Future<String> _deviceHash() async {
    final p = await SharedPreferences.getInstance();
    var id = p.getString('device_id');
    if (id == null) {
      final r = Random.secure();
      id = List.generate(32, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
      await p.setString('device_id', id);
    }
    return sha256.convert(utf8.encode(id)).toString();
  }

  /// How many different people reported this identifier. Sends only a 5-character hash prefix.
  static Future<CommunityHit?> lookup(String kind, String value) async {
    if (!configured) return null;
    final h = identHash(kind, value);
    try {
      final res = await http
          .post(Uri.parse('$_url/rest/v1/rpc/lookup_prefix'),
              headers: _headers, body: jsonEncode({'p_kind': kind, 'p_prefix': h.substring(0, 5)}))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final rows = jsonDecode(res.body) as List;
      for (final r in rows) {
        if ((r as Map)['ident_hash'] == h) {
          return CommunityHit((r['reporters'] as num).toInt(), r['top_category'] as String? ?? 'other');
        }
      }
      return const CommunityHit(0, 'other');
    } catch (_) {
      return null;
    }
  }

  static Future<bool> report(String kind, String value, String category) async {
    if (!configured) return false;
    try {
      final res = await http
          .post(Uri.parse('$_url/rest/v1/rpc/report_entity'),
              headers: _headers,
              body: jsonEncode({
                'p_kind': kind,
                'p_hash': identHash(kind, value),
                'p_category': category,
                'p_device': await _deviceHash(),
              }))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return false;
      return (jsonDecode(res.body) as Map)['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Gemini explanation of an already-redacted message.
  static Future<Explanation?> explain({
    required String redactedText,
    required String lang,
    required String type,
    required List<String> reasons,
  }) async {
    if (!configured) return null;
    try {
      final res = await http
          .post(Uri.parse('$_url/functions/v1/explain'),
              headers: _headers,
              body: jsonEncode({'text': redactedText, 'lang': lang, 'type': type, 'reasons': reasons}))
          .timeout(const Duration(seconds: 25));
      if (res.statusCode != 200) return null;
      final m = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return Explanation(m['summary'] as String? ?? '', List<String>.from(m['steps'] ?? const []));
    } catch (_) {
      return null;
    }
  }
}

class CommunityHit {
  final int reporters;
  final String category;
  const CommunityHit(this.reporters, this.category);
}

class Explanation {
  final String summary;
  final List<String> steps;
  const Explanation(this.summary, this.steps);
}

const reportCategories = ['upi_trick', 'kyc', 'digital_arrest', 'otp', 'job_lottery', 'investment', 'other'];
