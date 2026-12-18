enum SensitiveKind {
  face,
  schoolLogo,
  address,
  phoneNumber,
  idCard,
  qrCode,
  locationIndicator,
  document,
  vehiclePlate,
  uniform,
}

extension SensitiveKindX on SensitiveKind {
  String get label {
    switch (this) {
      case SensitiveKind.face:
        return 'Face detected';
      case SensitiveKind.schoolLogo:
        return 'School logo detected';
      case SensitiveKind.address:
        return 'Address detected';
      case SensitiveKind.phoneNumber:
        return 'Phone number detected';
      case SensitiveKind.idCard:
        return 'ID card detected';
      case SensitiveKind.qrCode:
        return 'QR code detected';
      case SensitiveKind.locationIndicator:
        return 'Location indicator detected';
      case SensitiveKind.document:
        return 'Document detected';
      case SensitiveKind.vehiclePlate:
        return 'Vehicle number plate detected';
      case SensitiveKind.uniform:
        return 'Uniform detected';
    }
  }

  String get hint {
    switch (this) {
      case SensitiveKind.face:
        return 'Faces can identify you or others.';
      case SensitiveKind.schoolLogo:
        return 'School branding can reveal location and routine.';
      case SensitiveKind.address:
        return 'Street/postal info may expose your home.';
      case SensitiveKind.phoneNumber:
        return 'Contact details enable direct outreach.';
      case SensitiveKind.idCard:
        return 'Government IDs are highly sensitive.';
      case SensitiveKind.qrCode:
        return 'QR codes may link to private accounts.';
      case SensitiveKind.locationIndicator:
        return 'Landmarks and street signs reveal location.';
      case SensitiveKind.document:
        return 'Documents may include personal data.';
      case SensitiveKind.vehiclePlate:
        return 'Plates can be looked up to a household.';
      case SensitiveKind.uniform:
        return 'Uniforms can identify school or workplace.';
    }
  }
}

class SensitiveRegion {
  final SensitiveKind kind;
  final double x; // 0..1 normalized box
  final double y;
  final double w;
  final double h;
  final double confidence;

  const SensitiveRegion({
    required this.kind,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.confidence,
  });
}

class ImageScanResult {
  final List<SensitiveRegion> regions;
  final List<String> rawTextSnippets; // sanitized
  final bool didFallbackToMock;
  final Duration scanDuration;

  const ImageScanResult({
    required this.regions,
    required this.rawTextSnippets,
    required this.didFallbackToMock,
    required this.scanDuration,
  });

  bool get hasFindings => regions.isNotEmpty;
  Set<SensitiveKind> get kinds => regions.map((r) => r.kind).toSet();
}
