class AppConfig {
  static const String appName = 'ScamShield';
  static const String appTagline = 'Behavioral Threat Intelligence Companion';
  static const String version = '1.0.0';

  // Mocked endpoints — swap when backend is ready
  static const String apiBase = 'https://mock.scamshield.local/api/v1';
  static const String wsBase = 'wss://mock.scamshield.local/realtime';

  // Toggle to use real ML Kit on-device or mock-only
  static const bool useOnDeviceMLKit = true;

  // Privacy: how long anonymized risk metadata is retained on-device (mock)
  static const int retentionDays = 30;
}

/// Symbolic identifiers — never real platform credentials, never tied to identity.
class Platforms {
  static const String gaming = 'GAMING_LOBBY';
  static const String voiceChat = 'VOICE_CHAT';
  static const String socialDM = 'SOCIAL_DM';
  static const String publicChat = 'PUBLIC_CHAT';
  static const String forum = 'FORUM_THREAD';
  static const String livestream = 'LIVESTREAM_CHAT';
}

class GroomingStages {
  static const String trustBuilding = 'Trust Building';
  static const String emotionalBonding = 'Emotional Bonding';
  static const String isolation = 'Isolation Attempts';
  static const String secrecy = 'Secrecy Reinforcement';
  static const String migration = 'Platform Migration';
  static const String escalation = 'Escalation Attempts';

  static const List<String> ordered = [
    trustBuilding,
    emotionalBonding,
    isolation,
    secrecy,
    migration,
    escalation,
  ];
}
