import 'dart:async';

import '../data/mock_data.dart';
import '../models/behavioral_fingerprint.dart';
import '../models/threat_event.dart';

/// Mock API. Replace internals with `package:http` calls when the backend is live.
class ApiService {
  Future<List<ThreatEvent>> fetchThreats() async {
    await Future.delayed(const Duration(milliseconds: 600));
    return MockData.seedThreats();
  }

  Future<List<BehavioralFingerprint>> fetchFingerprints() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return MockData.seedFingerprints();
  }

  Future<List<TimelineMarker>> fetchTimeline(String fingerprintId) async {
    await Future.delayed(const Duration(milliseconds: 400));
    return MockData.seedTimeline(fingerprintId);
  }

  Future<Map<String, int>> fetchPlatformDistribution() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return MockData.platformDistribution();
  }

  Future<Map<String, int>> fetchLanguageDistribution() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return MockData.languageDistribution();
  }

  Future<Map<String, int>> fetchStageDistribution() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return MockData.stageDistribution();
  }

  Future<List<double>> fetchTrend() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return MockData.trendLast14Days();
  }
}
