import 'dart:math';

import '../models/image_scan_result.dart';

/// Web-safe stub for on-device privacy scanner.
/// Uses deterministic mock findings since ML Kit is unavailable on Web.
class ImageScanner {
  Future<ImageScanResult> scan(String filePath) async {
    final stopwatch = Stopwatch()..start();
    // Simulate some local scanning time
    await Future.delayed(const Duration(milliseconds: 600));
    final regions = _mockFindings(filePath);
    stopwatch.stop();

    return ImageScanResult(
      regions: regions,
      rawTextSnippets: [],
      didFallbackToMock: true,
      scanDuration: stopwatch.elapsed,
    );
  }

  Future<void> dispose() async {}

  List<SensitiveRegion> _mockFindings(String path) {
    final seed = path.hashCode;
    final rng = Random(seed);
    final pool = [
      const SensitiveRegion(
        kind: SensitiveKind.face,
        x: 0.15, y: 0.10, w: 0.30, h: 0.30, confidence: 0.93,
      ),
      const SensitiveRegion(
        kind: SensitiveKind.schoolLogo,
        x: 0.55, y: 0.08, w: 0.30, h: 0.18, confidence: 0.71,
      ),
      const SensitiveRegion(
        kind: SensitiveKind.address,
        x: 0.10, y: 0.72, w: 0.70, h: 0.08, confidence: 0.66,
      ),
      const SensitiveRegion(
        kind: SensitiveKind.locationIndicator,
        x: 0.40, y: 0.45, w: 0.35, h: 0.20, confidence: 0.62,
      ),
    ];
    final n = 2 + rng.nextInt(2);
    pool.shuffle(rng);
    return pool.take(n).toList();
  }
}
