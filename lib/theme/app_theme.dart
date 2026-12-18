import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ScamShield palette: deep navy base, cyan/teal intelligence accent,
/// muted amber for "suspicious", soft coral for "high risk" — never alarming red.
class AppColors {
  // Backgrounds
  static const Color bgDeep = Color(0xFF050814);
  static const Color bgBase = Color(0xFF0A0F1F);
  static const Color bgCard = Color(0xFF111A2E);
  static const Color bgElev = Color(0xFF1A2540);
  static const Color bgGlass = Color(0x331A2540);

  // Borders / hairlines
  static const Color border = Color(0xFF1F2C4A);
  static const Color borderSoft = Color(0x33A8C0FF);

  // Text
  static const Color textPrimary = Color(0xFFE6ECFF);
  static const Color textSecondary = Color(0xFF9AA8C7);
  static const Color textMuted = Color(0xFF6878A0);

  // Brand / intelligence accent (cyan-teal)
  static const Color accent = Color(0xFF38E1C6);
  static const Color accentSoft = Color(0xFF1FA39A);
  static const Color accentGlow = Color(0x3338E1C6);

  // Secondary accent (soft violet for AI/insights)
  static const Color violet = Color(0xFF8B7CFF);
  static const Color violetSoft = Color(0x338B7CFF);

  // Risk levels — calm, never panic-red
  static const Color safe = Color(0xFF4ADE80);
  static const Color safeSoft = Color(0x334ADE80);

  static const Color suspicious = Color(0xFFFFC678); // muted amber
  static const Color suspiciousSoft = Color(0x33FFC678);

  static const Color highRisk = Color(0xFFFF7A8A); // soft coral, not red
  static const Color highRiskSoft = Color(0x33FF7A8A);

  // Platform tints
  static const Color platformGaming = Color(0xFF8B7CFF);
  static const Color platformSocial = Color(0xFF38E1C6);
  static const Color platformChat = Color(0xFF7AB8FF);
  static const Color platformForum = Color(0xFFFFC678);
}

class AppGradients {
  static const LinearGradient bgVignette = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0A0F1F), Color(0xFF050814)],
  );

  static const LinearGradient cardGlow = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF152040), Color(0xFF0E1428)],
  );

  static const LinearGradient accentSweep = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF38E1C6), Color(0xFF8B7CFF)],
  );

  static const LinearGradient suspiciousFade = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0x33FFC678), Color(0x11FFC678)],
  );

  static const LinearGradient highRiskFade = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0x33FF7A8A), Color(0x11FF7A8A)],
  );

  static const LinearGradient safeFade = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0x334ADE80), Color(0x114ADE80)],
  );
}

class AppRadius {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;
}

class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

class AppTheme {
  static ThemeData dark() {
    final base = ThemeData.dark(useMaterial3: true);
    final textTheme = GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bgBase,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accent,
        secondary: AppColors.violet,
        surface: AppColors.bgCard,
        onPrimary: AppColors.bgDeep,
        onSecondary: AppColors.textPrimary,
        onSurface: AppColors.textPrimary,
        error: AppColors.highRisk,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.spaceGrotesk(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.bgCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
          side: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.bgDeep,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.textMuted,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.bgDeep,
        indicatorColor: AppColors.accentGlow,
        labelTextStyle: WidgetStatePropertyAll(
          GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500),
        ),
        iconTheme: const WidgetStatePropertyAll(
          IconThemeData(color: AppColors.textSecondary),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.bgDeep,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.borderSoft),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? AppColors.accent : AppColors.textMuted),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? AppColors.accentGlow
                : AppColors.bgElev),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.accent,
        linearTrackColor: AppColors.bgElev,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.bgElev,
        contentTextStyle: GoogleFonts.inter(color: AppColors.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
  }

  // Typography helpers
  static TextStyle display(BuildContext c) => GoogleFonts.spaceGrotesk(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: AppColors.textPrimary,
      );
  static TextStyle h1(BuildContext c) => GoogleFonts.spaceGrotesk(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      );
  static TextStyle h2(BuildContext c) => GoogleFonts.spaceGrotesk(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      );
  static TextStyle label(BuildContext c) => GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.2,
        color: AppColors.textSecondary,
      );
  static TextStyle mono(BuildContext c, {Color? color}) =>
      GoogleFonts.jetBrainsMono(
        fontSize: 12,
        color: color ?? AppColors.textSecondary,
        letterSpacing: 0.3,
      );
}
