import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../config/app_config.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_backdrop.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2400), () {
      if (mounted) context.go('/auth');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AmbientBackdrop(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _logo()
                  .animate()
                  .fadeIn(duration: 600.ms)
                  .scale(begin: const Offset(0.85, 0.85)),
              const SizedBox(height: AppSpacing.xl),
              Text(AppConfig.appName, style: AppTheme.display(context))
                  .animate()
                  .fadeIn(delay: 300.ms, duration: 700.ms)
                  .slideY(begin: 0.2),
              const SizedBox(height: 6),
              Text(
                AppConfig.appTagline,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  letterSpacing: 0.4,
                ),
              )
                  .animate()
                  .fadeIn(delay: 500.ms, duration: 700.ms)
                  .slideY(begin: 0.2),
              const SizedBox(height: AppSpacing.xxl),
              SizedBox(
                width: 140,
                child: const LinearProgressIndicator(
                  minHeight: 2,
                ),
              ).animate().fadeIn(delay: 700.ms),
              const SizedBox(height: 20),
              const Text(
                'Privacy-preserving • On-device first',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  letterSpacing: 1.0,
                ),
              ).animate().fadeIn(delay: 900.ms),
            ],
          ),
        ),
      ),
    );
  }

  Widget _logo() {
    return Container(
      width: 92,
      height: 92,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          colors: [Color(0xFF1E2D55), Color(0xFF0A0F1F)],
        ),
        boxShadow: [
          BoxShadow(
              color: AppColors.accent.withOpacity(0.35),
              blurRadius: 40,
              spreadRadius: 1),
        ],
        border: Border.all(color: AppColors.accent.withOpacity(0.4)),
      ),
      child: const Icon(Icons.shield_moon_rounded,
          size: 44, color: AppColors.accent),
    );
  }
}
