import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum RiskLevel { safe, suspicious, highRisk }

extension RiskLevelX on RiskLevel {
  String get label {
    switch (this) {
      case RiskLevel.safe:
        return 'Safe';
      case RiskLevel.suspicious:
        return 'Suspicious';
      case RiskLevel.highRisk:
        return 'High Risk';
    }
  }

  String get short {
    switch (this) {
      case RiskLevel.safe:
        return 'SAFE';
      case RiskLevel.suspicious:
        return 'SUSPICIOUS';
      case RiskLevel.highRisk:
        return 'HIGH';
    }
  }

  Color get color {
    switch (this) {
      case RiskLevel.safe:
        return AppColors.safe;
      case RiskLevel.suspicious:
        return AppColors.suspicious;
      case RiskLevel.highRisk:
        return AppColors.highRisk;
    }
  }

  Color get softColor {
    switch (this) {
      case RiskLevel.safe:
        return AppColors.safeSoft;
      case RiskLevel.suspicious:
        return AppColors.suspiciousSoft;
      case RiskLevel.highRisk:
        return AppColors.highRiskSoft;
    }
  }

  IconData get icon {
    switch (this) {
      case RiskLevel.safe:
        return Icons.shield_outlined;
      case RiskLevel.suspicious:
        return Icons.info_outline;
      case RiskLevel.highRisk:
        return Icons.security;
    }
  }
}

RiskLevel riskFromScore(double score) {
  if (score < 0.35) return RiskLevel.safe;
  if (score < 0.7) return RiskLevel.suspicious;
  return RiskLevel.highRisk;
}
