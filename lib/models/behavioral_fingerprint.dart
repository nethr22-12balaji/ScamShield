import 'risk_level.dart';

/// Anonymized behavioral fingerprint of a threat actor.
/// Contains NO real identity, username, or PII.
class BehavioralFingerprint {
  final String id; // ACT-XXXX
  final String manipulationStyle;
  final double linguisticSimilarity; // 0..1 vs known cluster
  final List<String> targetingPatterns;
  final List<String> platformsObserved;
  final String typicalEscalationWindow; // e.g. "48–72h"
  final String interactionTimingProfile; // e.g. "late evening, weekends"
  final int correlatedEvents;
  final RiskLevel riskLevel;

  const BehavioralFingerprint({
    required this.id,
    required this.manipulationStyle,
    required this.linguisticSimilarity,
    required this.targetingPatterns,
    required this.platformsObserved,
    required this.typicalEscalationWindow,
    required this.interactionTimingProfile,
    required this.correlatedEvents,
    required this.riskLevel,
  });
}

class TimelineMarker {
  final DateTime timestamp;
  final String stage;
  final String description; // sanitized
  final RiskLevel riskLevel;
  final String platform;

  const TimelineMarker({
    required this.timestamp,
    required this.stage,
    required this.description,
    required this.riskLevel,
    required this.platform,
  });
}
