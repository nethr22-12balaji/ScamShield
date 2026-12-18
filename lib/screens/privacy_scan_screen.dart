import '../utils/web_safe_image.dart';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/image_scan_result.dart';
import '../providers/settings_provider.dart';
import '../services/image_scanner.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_backdrop.dart';
import '../widgets/glass_card.dart';
import '../widgets/section_header.dart';

class PrivacyScanScreen extends StatefulWidget {
  const PrivacyScanScreen({super.key});

  @override
  State<PrivacyScanScreen> createState() => _PrivacyScanScreenState();
}

class _PrivacyScanScreenState extends State<PrivacyScanScreen> {
  static const _scannerChannel = MethodChannel('scamshield/screen_scanner');
  final _scanner = ImageScanner();
  final _picker = ImagePicker();

  XFile? _file;
  ImageScanResult? _result;
  bool _scanning = false;
  bool _blurApplied = false;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  Future<void> _startSystemScan() async {
    try {
      await _scannerChannel.invokeMethod('startScanner');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('System-wide scanner started.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to start scanner: $e')),
      );
    }
  }

  Future<void> _stopSystemScan() async {
    try {
      await _scannerChannel.invokeMethod('stopScanner');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('System-wide scanner stopped.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to stop scanner: $e')),
      );
    }
  }

  Future<void> _pick(ImageSource src) async {
    if (!context.read<SettingsProvider>().consentImageScanning) {
      _showConsentNeeded();
      return;
    }
    try {
      final x = await _picker.pickImage(source: src, imageQuality: 90);
      if (x == null) return;
      setState(() {
        _file = x;
        _result = null;
        _blurApplied = false;
        _scanning = true;
      });
      final r = await _scanner.scan(_file!.path);
      if (!mounted) return;
      setState(() {
        _result = r;
        _scanning = false;
      });
      if (r.hasFindings) _showFindingsModal();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load image: $e')),
      );
      setState(() => _scanning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Protection')),
      body: AmbientBackdrop(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 100),
          children: [
            _intro(),
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(
                label: 'PRE-SHARE SCAN', icon: Icons.image_search),
            _previewBox(),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _scanning ? null : () => _pick(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('Pick from gallery'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _scanning ? null : () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: const Text('Use camera'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_result != null) _resultsCard(_result!),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(
                label: 'SYSTEM-WIDE SCANNER', icon: Icons.screen_search_desktop_outlined),
            const SizedBox(height: AppSpacing.md),
            GlassCard(
              child: Column(
                children: [
                  const Text(
                    'Passively scans your entire phone screen for sensitive information '
                    'and draws redaction blurs natively across all apps.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5, height: 1.5),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _startSystemScan,
                          icon: const Icon(Icons.play_arrow_outlined, size: 18),
                          label: const Text('Start'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _stopSystemScan,
                          icon: const Icon(Icons.stop_outlined, size: 18),
                          label: const Text('Stop'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _intro() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.privacy_tip_outlined,
                  color: AppColors.accent, size: 18),
              const SizedBox(width: 8),
              Text('On-device privacy scan',
                  style: AppTheme.h2(context).copyWith(fontSize: 15)),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Before you share an image, ScamShield scans it on your device for personally identifying details. '
            'Nothing leaves your phone.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _previewBox() {
    if (_scanning) {
      return AspectRatio(
        aspectRatio: 1,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Scanning on device…',
                    style: TextStyle(color: AppColors.textSecondary)),
              ],
            ),
          ),
        ),
      );
    }
    if (_file == null) {
      return AspectRatio(
        aspectRatio: 1,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.image_outlined,
                    size: 36, color: AppColors.textMuted),
                SizedBox(height: 8),
                Text('Select or capture an image to scan',
                    style: TextStyle(color: AppColors.textSecondary)),
              ],
            ),
          ),
        ),
      );
    }
    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Stack(
          children: [
            Positioned.fill(
              child: buildWebSafeImage(_file!.path, BoxFit.cover),
            ),
            if (_blurApplied)
              Positioned.fill(
                child: BackdropOverlay(regions: _result?.regions ?? []),
              ),
            if (_result != null)
              ..._result!.regions.map((r) => _BoxOverlay(region: r)),
          ],
        ),
      ),
    );
  }

  Widget _resultsCard(ImageScanResult r) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                r.hasFindings
                    ? Icons.warning_amber_rounded
                    : Icons.verified_outlined,
                color:
                    r.hasFindings ? AppColors.suspicious : AppColors.safe,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                r.hasFindings ? 'Sensitive content detected' : 'No findings',
                style: AppTheme.h2(context).copyWith(fontSize: 14.5),
              ),
              const Spacer(),
              Text(
                '${r.scanDuration.inMilliseconds}ms',
                style: AppTheme.mono(context),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            r.didFallbackToMock
                ? 'Hybrid scan: heuristic analysis (ML Kit unavailable on this device).'
                : 'Hybrid scan: on-device ML Kit + heuristics.',
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
            ),
          ),
          if (r.hasFindings) ...[
            const SizedBox(height: AppSpacing.md),
            ...r.kinds.map((k) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline,
                          size: 14, color: AppColors.suspicious),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${k.label} — ${k.hint}',
                          style: const TextStyle(
                              color: AppColors.textPrimary, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                )),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() {
                      _file = null;
                      _result = null;
                      _blurApplied = false;
                    }),
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _blurApplied = !_blurApplied),
                    icon: Icon(
                        _blurApplied
                            ? Icons.blur_off_outlined
                            : Icons.blur_on_outlined,
                        size: 16),
                    label:
                        Text(_blurApplied ? 'Remove blur' : 'Blur regions'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.suspicious,
                      foregroundColor: AppColors.bgDeep,
                    ),
                    onPressed: () => _confirmContinue(),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Continue'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _confirmContinue() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        title: const Text('Share anyway?'),
        content: const Text(
          'ScamShield flagged sensitive details. You retain full control — please confirm you want to share.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Share simulated.')),
              );
            },
            child: const Text('Share'),
          ),
        ],
      ),
    );
  }

  void _showFindingsModal() {
    final r = _result!;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.shield_moon_outlined,
                    color: AppColors.suspicious),
                const SizedBox(width: 8),
                Text('This image may expose personal info',
                    style: AppTheme.h2(context).copyWith(fontSize: 15)),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Detected on-device — no upload occurred.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 12),
            ...r.kinds.map((k) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.fiber_manual_record,
                          size: 6, color: AppColors.suspicious),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(k.label,
                              style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 13))),
                    ],
                  ),
                )),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      setState(() {
                        _file = null;
                        _result = null;
                        _blurApplied = false;
                      });
                    },
                    child: const Text('Cancel upload'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      setState(() => _blurApplied = true);
                    },
                    child: const Text('Blur regions'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Continue anyway',
                  style: TextStyle(color: AppColors.textMuted)),
            ),
          ],
        ),
      ),
    );
  }

  void _showConsentNeeded() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            'Image scanning is disabled in your privacy settings. Enable it to scan.'),
      ),
    );
  }
}

/// Subtle blur over the whole image when the user requested redaction.
class BackdropOverlay extends StatelessWidget {
  final List<SensitiveRegion> regions;
  const BackdropOverlay({super.key, required this.regions});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bgDeep.withOpacity(0.75),
      child: const Center(
        child: Text(
          'Redacted preview',
          style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
        ),
      ),
    );
  }
}

class _BoxOverlay extends StatelessWidget {
  final SensitiveRegion region;
  const _BoxOverlay({required this.region});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, c) => Positioned(
        left: region.x * c.maxWidth,
        top: region.y * c.maxHeight,
        width: region.w * c.maxWidth,
        height: region.h * c.maxHeight,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.suspicious, width: 1.5),
            borderRadius: BorderRadius.circular(6),
            color: AppColors.suspicious.withOpacity(0.10),
          ),
          padding: const EdgeInsets.all(2),
          alignment: Alignment.topLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.suspicious,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              region.kind.label,
              style: const TextStyle(
                color: AppColors.bgDeep,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
