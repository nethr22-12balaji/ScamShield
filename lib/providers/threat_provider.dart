import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/behavioral_fingerprint.dart';
import '../models/risk_level.dart';
import '../models/threat_event.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../services/accessibility_service.dart';

class ThreatProvider extends ChangeNotifier {
  final ApiService _api;
  
  // We no longer need RealtimeService, just using the API service signature to avoid breaking main.dart injection
  ThreatProvider(this._api, dynamic _unusedRealtime);

  static const _storageKey = 'guardian_threat_logs';

  final List<ThreatEvent> _threats = [];
  List<BehavioralFingerprint> _fingerprints = [];
  bool _loading = false;
  bool _streamActive = false;
  StreamSubscription? _sub;

  // Deduplication: track snippet hashes we've already logged
  final Set<String> _seenSnippets = {};

  List<ThreatEvent> get threats => List.unmodifiable(_threats);
  List<BehavioralFingerprint> get fingerprints =>
      List.unmodifiable(_fingerprints);
  bool get loading => _loading;
  bool get streamActive => _streamActive;

  int get activeHigh =>
      _threats.where((t) => t.riskLevel == RiskLevel.highRisk).length;
  int get activeSuspicious =>
      _threats.where((t) => t.riskLevel == RiskLevel.suspicious).length;
  int get activeSafe =>
      _threats.where((t) => t.riskLevel == RiskLevel.safe).length;

  Future<void> bootstrap() async {
    _loading = true;
    notifyListeners();
    // Load persisted threats from local storage
    await _loadFromStorage();
    _loading = false;
    notifyListeners();
  }

  void startStream() {
    if (_streamActive) return;
    
    _sub = AccessibilityService.threatStream.listen((event) {
      if (event is String) {
        try {
          final data = jsonDecode(event);
          final rawApp = data['appName'] ?? data['platform'] ?? 'Unknown App';
          final snippet = data['sampleSnippet'] ?? '';
          
          // Deduplicate: skip if we've already logged this exact snippet
          final snippetKey = snippet.toString().trim().toLowerCase();
          if (_seenSnippets.contains(snippetKey)) return;
          
          _onIncoming(ThreatEvent(
            id: data['id'] ?? 'THR-${DateTime.now().millisecondsSinceEpoch % 10000}',
            fingerprintId: data['fingerprintId'] ?? 'ACT-LIVE',
            platform: _formatAppName(rawApp),
            groomingStage: data['groomingStage'] ?? 'Detection',
            confidence: (data['confidence'] as num?)?.toDouble() ?? 0.8,
            behavioralIndicators: List<String>.from(data['behavioralIndicators'] ?? []),
            semanticReasoning: data['semanticReasoning'] ?? 'Live AI detection',
            multilingualNotes: data['multilingualNotes'] ?? '',
            sampleSnippet: snippet,
            detectedAt: DateTime.now(),
            riskLevel: _parseRisk(data['riskLevel']),
            migrationSuggestions: [],
            appName: _formatAppName(rawApp),
            senderName: data['senderName'] ?? 'Unknown Group/Sender',
          ));
        } catch (e) {
          debugPrint('Error parsing threat event: $e');
        }
      }
    });
    _streamActive = true;
    notifyListeners();
  }
  
  String _formatAppName(String pkg) {
    final lower = pkg.toLowerCase();
    if (lower.contains('whatsapp')) return 'WhatsApp';
    if (lower.contains('instagram')) return 'Instagram';
    if (lower.contains('snapchat')) return 'Snapchat';
    if (lower.contains('discord')) return 'Discord';
    if (lower.contains('facebook.orca')) return 'Messenger';
    if (lower.contains('telegram')) return 'Telegram';
    if (lower.contains('tiktok')) return 'TikTok';
    if (pkg.contains('.')) {
      final parts = pkg.split('.');
      if (parts.isNotEmpty) {
        final last = parts.last;
        if (last.length > 1) return last[0].toUpperCase() + last.substring(1);
      }
    }
    return pkg;
  }
  
  RiskLevel _parseRisk(String? val) {
    if (val == 'HIGH_RISK') return RiskLevel.highRisk;
    if (val == 'SUSPICIOUS') return RiskLevel.suspicious;
    return RiskLevel.safe;
  }

  void stopStream() {
    _sub?.cancel();
    _sub = null;
    _streamActive = false;
    notifyListeners();
  }

  void _onIncoming(ThreatEvent t) {
    final snippetKey = t.sampleSnippet.trim().toLowerCase();
    _seenSnippets.add(snippetKey);
    _threats.insert(0, t);
    if (_threats.length > 200) _threats.removeLast();
    if (t.riskLevel == RiskLevel.highRisk) {
      NotificationService.show(
        title: 'High-risk pattern detected',
        body: 'Anonymized signal detected on ${t.platform}. Tap for details.',
      );
    }
    _saveToStorage();
    notifyListeners();
  }

  ThreatEvent? findById(String id) {
    for (final t in _threats) {
      if (t.id == id) return t;
    }
    return null;
  }

  List<ThreatEvent> byFingerprint(String fingerprintId) =>
      _threats.where((t) => t.fingerprintId == fingerprintId).toList();

  // ---- Persistence ----

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = _threats.map((t) => _threatToJson(t)).toList();
      await prefs.setString(_storageKey, jsonEncode(jsonList));
    } catch (e) {
      debugPrint('Error saving threats: $e');
    }
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(raw);
        _threats.clear();
        _seenSnippets.clear();
        for (final item in jsonList) {
          final t = _threatFromJson(item);
          _threats.add(t);
          _seenSnippets.add(t.sampleSnippet.trim().toLowerCase());
        }
      }
    } catch (e) {
      debugPrint('Error loading threats: $e');
    }
  }

  Map<String, dynamic> _threatToJson(ThreatEvent t) {
    return {
      'id': t.id,
      'fingerprintId': t.fingerprintId,
      'platform': t.platform,
      'groomingStage': t.groomingStage,
      'confidence': t.confidence,
      'behavioralIndicators': t.behavioralIndicators,
      'semanticReasoning': t.semanticReasoning,
      'multilingualNotes': t.multilingualNotes,
      'sampleSnippet': t.sampleSnippet,
      'detectedAt': t.detectedAt.toIso8601String(),
      'riskLevel': t.riskLevel == RiskLevel.highRisk ? 'HIGH_RISK' : t.riskLevel == RiskLevel.suspicious ? 'SUSPICIOUS' : 'SAFE',
      'appName': t.appName,
      'senderName': t.senderName,
    };
  }

  ThreatEvent _threatFromJson(Map<String, dynamic> data) {
    return ThreatEvent(
      id: data['id'] ?? '',
      fingerprintId: data['fingerprintId'] ?? '',
      platform: data['platform'] ?? '',
      groomingStage: data['groomingStage'] ?? '',
      confidence: (data['confidence'] as num?)?.toDouble() ?? 0.0,
      behavioralIndicators: List<String>.from(data['behavioralIndicators'] ?? []),
      semanticReasoning: data['semanticReasoning'] ?? '',
      multilingualNotes: data['multilingualNotes'] ?? '',
      sampleSnippet: data['sampleSnippet'] ?? '',
      detectedAt: DateTime.tryParse(data['detectedAt'] ?? '') ?? DateTime.now(),
      riskLevel: _parseRisk(data['riskLevel']),
      migrationSuggestions: [],
      appName: data['appName'] ?? '',
      senderName: data['senderName'] ?? '',
    );
  }

  void removeThreat(String id) {
    _threats.removeWhere((t) => t.id == id);
    _saveToStorage();
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
