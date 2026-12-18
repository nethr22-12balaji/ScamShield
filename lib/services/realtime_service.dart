import 'dart:async';
import 'dart:math';

import '../config/app_config.dart';
import '../data/mock_data.dart';
import '../models/risk_level.dart';
import '../models/threat_event.dart';

/// Simulates a Socket.IO realtime stream when no backend is reachable.
/// Emits sanitized, anonymized threat events at calm intervals.
class RealtimeService {
  final _controller = StreamController<ThreatEvent>.broadcast();
  Timer? _timer;
  final _rng = Random();

  Stream<ThreatEvent> get stream => _controller.stream;

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 14), (_) => _emit());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    stop();
    _controller.close();
  }

  void _emit() {
    final pool = MockData.seedThreats();
    final base = pool[_rng.nextInt(pool.length)];

    // Re-issue with new id and "now" timestamp; jitter the confidence slightly.
    final nudged = (base.confidence + (_rng.nextDouble() - 0.5) * 0.08)
        .clamp(0.05, 0.99)
        .toDouble();
    final lvl = riskFromScore(nudged);

    final emitted = ThreatEvent(
      id: 'THR-${_rng.nextInt(0xFFFF).toRadixString(16).toUpperCase().padLeft(4, '0')}',
      fingerprintId: base.fingerprintId,
      platform: base.platform,
      groomingStage: base.groomingStage,
      confidence: nudged,
      behavioralIndicators: base.behavioralIndicators,
      semanticReasoning: base.semanticReasoning,
      multilingualNotes: base.multilingualNotes,
      sampleSnippet: base.sampleSnippet,
      detectedAt: DateTime.now(),
      riskLevel: lvl,
      migrationSuggestions: base.migrationSuggestions,
      appName: base.platform,
      senderName: 'Unknown',
    );
    _controller.add(emitted);
  }

  // Placeholder for swapping in real socket_io_client without changing callers.
  // ignore: unused_element
  void _connectSocketIo() {
    // final socket = io.io(AppConfig.wsBase, ...);
    // socket.on('threat', (data) => _controller.add(ThreatEvent.fromJson(data)));
    assert(AppConfig.wsBase.isNotEmpty);
  }
}
