import 'risk_level.dart';

/// An anonymized behavioral threat event.
/// IMPORTANT: never carries real usernames, identities, or raw conversation text.
/// `sampleSnippet` is a sanitized excerpt safe for explainable display.
class ThreatEvent {
  final String id; // anonymized e.g. THR-7F3A
  final String fingerprintId; // anonymized actor fingerprint, e.g. ACT-B91C
  final String platform; // symbolic platform code
  final String groomingStage;
  final double confidence; // 0..1
  final List<String> behavioralIndicators;
  final String semanticReasoning;
  final String multilingualNotes;
  final String sampleSnippet; // sanitized for display, never raw private content
  final DateTime detectedAt;
  final RiskLevel riskLevel;
  final List<String> migrationSuggestions; // e.g. ["VOICE_CHAT", "SOCIAL_DM"]
  final String appName;
  final String senderName;

  const ThreatEvent({
    required this.id,
    required this.fingerprintId,
    required this.platform,
    required this.groomingStage,
    required this.confidence,
    required this.behavioralIndicators,
    required this.semanticReasoning,
    required this.multilingualNotes,
    required this.sampleSnippet,
    required this.detectedAt,
    required this.riskLevel,
    required this.migrationSuggestions,
    required this.appName,
    required this.senderName,
  });

  ThreatEvent copyWith({RiskLevel? riskLevel, double? confidence}) =>
      ThreatEvent(
        id: id,
        fingerprintId: fingerprintId,
        platform: platform,
        groomingStage: groomingStage,
        confidence: confidence ?? this.confidence,
        behavioralIndicators: behavioralIndicators,
        semanticReasoning: semanticReasoning,
        multilingualNotes: multilingualNotes,
        sampleSnippet: sampleSnippet,
        detectedAt: detectedAt,
        riskLevel: riskLevel ?? this.riskLevel,
        migrationSuggestions: migrationSuggestions,
        appName: appName,
        senderName: senderName,
      );
}
