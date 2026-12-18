import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// A subtle animated radial glow behind the dashboard. Calm, not flashy.
class AmbientBackdrop extends StatefulWidget {
  final Widget child;
  const AmbientBackdrop({super.key, required this.child});

  @override
  State<AmbientBackdrop> createState() => _AmbientBackdropState();
}

class _AmbientBackdropState extends State<AmbientBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(gradient: AppGradients.bgVignette),
        ),
        AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            return Positioned(
              top: -120 + 40 * _ctrl.value,
              right: -100 + 30 * _ctrl.value,
              child: _glow(AppColors.accent.withOpacity(0.18), 320),
            );
          },
        ),
        AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            return Positioned(
              bottom: -160 - 30 * _ctrl.value,
              left: -120 + 20 * _ctrl.value,
              child: _glow(AppColors.violet.withOpacity(0.14), 360),
            );
          },
        ),
        widget.child,
      ],
    );
  }

  Widget _glow(Color c, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [c, Colors.transparent],
          stops: const [0.0, 1.0],
        ),
      ),
    );
  }
}
