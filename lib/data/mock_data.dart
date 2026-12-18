import '../config/app_config.dart';
import '../models/behavioral_fingerprint.dart';
import '../models/risk_level.dart';
import '../models/threat_event.dart';

class MockData {
  static DateTime _ago(Duration d) => DateTime.now().subtract(d);

  static List<ThreatEvent> seedThreats() => [];
  static List<BehavioralFingerprint> seedFingerprints() => [];
  static List<TimelineMarker> seedTimeline(String fingerprintId) => [];
  
  // Analytics
  static Map<String, int> platformDistribution() => {};
  static Map<String, int> languageDistribution() => {};
  static Map<String, int> stageDistribution() => {};
  static List<double> trendLast14Days() => [];
}
