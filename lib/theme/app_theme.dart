import 'package:flutter/cupertino.dart' show CupertinoThemeData;
import 'package:flutter/material.dart';

import '../widgets/liquid_glass.dart';

class AppColors {
  // Sober dark/black default palette
  static const Color background = Color(0xFF000000);
  static const Color surface = Color(0xFF0F1115);
  static const Color surfaceMuted = Color(0xFF161920);
  static const Color surfaceHighlight = Color(0xFF1F232D);
  static const Color border = Color(0xFF222631);
  static const Color borderStrong = Color(0xFF323846);

  static const Color indigo = Color(0xFF4F46E5);
  static const Color indigoLight = Color(0xFF818CF8);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color cyanLight = Color(0xFF67E8F9);
  static const Color emerald = Color(0xFF059669);
  static const Color emeraldLight = Color(0xFF6EE7B7);
  static const Color amber = Color(0xFFF59E0B);
  static const Color amberLight = Color(0xFFFCD34D);
  static const Color rose = Color(0xFFE11D48);
  static const Color roseLight = Color(0xFFFDA4AF);

  static const Color textPrimary = Color(0xFFF4F5F7);
  static const Color textSecondary = Color(0xFF9CA3AF);
  static const Color textMuted = Color(0xFF6B7280);

  static AppPalette of(BuildContext context) => AppPalette.of(context);
}

class AppPalette {
  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color surfaceHighlight;
  final Color border;
  final Color borderStrong;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color indigoAccent;
  final Color cyanAccent;
  final Color emeraldAccent;
  final Color amberAccent;
  final Color roseAccent;

  const AppPalette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.surfaceHighlight,
    required this.border,
    required this.borderStrong,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.indigoAccent,
    required this.cyanAccent,
    required this.emeraldAccent,
    required this.amberAccent,
    required this.roseAccent,
  });

  bool get isDark => brightness == Brightness.dark;

  static const AppPalette dark = AppPalette(
    brightness: Brightness.dark,
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceMuted: AppColors.surfaceMuted,
    surfaceHighlight: AppColors.surfaceHighlight,
    border: AppColors.border,
    borderStrong: AppColors.borderStrong,
    divider: Color(0x14FFFFFF),
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textMuted,
    indigoAccent: AppColors.indigoLight,
    cyanAccent: AppColors.cyanLight,
    emeraldAccent: AppColors.emeraldLight,
    amberAccent: AppColors.amberLight,
    roseAccent: AppColors.roseLight,
  );

  static const AppPalette light = AppPalette(
    brightness: Brightness.light,
    background: Color(0xFFF3F4F6),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF8FAFC),
    surfaceHighlight: Color(0xFFE5E7EB),
    border: Color(0xFFE2E8F0),
    borderStrong: Color(0xFFCBD5E1),
    divider: Color(0x14000000),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF64748B),
    indigoAccent: Color(0xFF4338CA),
    cyanAccent: Color(0xFF0E7490),
    emeraldAccent: Color(0xFF047857),
    amberAccent: Color(0xFFB45309),
    roseAccent: Color(0xFFBE123C),
  );

  static AppPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.light ? light : dark;
  }
}

extension TrackItThemeContext on BuildContext {
  AppPalette get palette => AppPalette.of(this);
}

/// iOS-style rubber-band bouncing scroll physics across all platforms.
class LiquidScrollBehavior extends MaterialScrollBehavior {
  const LiquidScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  }
}

ThemeData _buildThemeFromPalette(AppPalette p) {
  final isDark = p.isDark;
  final base = isDark
      ? ThemeData.dark(useMaterial3: true)
      : ThemeData.light(useMaterial3: true);

  return base.copyWith(
    brightness: p.brightness,
    scaffoldBackgroundColor: p.background,
    cupertinoOverrideTheme: CupertinoThemeData(
      brightness: p.brightness,
      primaryColor: p.indigoAccent,
    ),
    colorScheme: (isDark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
      primary: AppColors.indigo,
      secondary: AppColors.cyan,
      surface: p.surface,
      error: AppColors.rose,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: p.textPrimary,
      onError: Colors.white,
    ),
    textTheme: base.textTheme.copyWith(
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.45,
        color: p.textPrimary,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.35,
        color: p.textPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: p.textPrimary,
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.iOS: LiquidSwipeBackPageTransitionsBuilder(),
        TargetPlatform.macOS: LiquidSwipeBackPageTransitionsBuilder(),
        TargetPlatform.android: LiquidSwipeBackPageTransitionsBuilder(),
        TargetPlatform.windows: LiquidSwipeBackPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: p.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.indigo,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, letterSpacing: -0.1),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.textPrimary,
        backgroundColor: p.surfaceMuted,
        side: BorderSide(color: p.borderStrong),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, letterSpacing: -0.1),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
    ),
    cardTheme: CardThemeData(
      color: p.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: p.border),
      ),
      margin: EdgeInsets.zero,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: p.surfaceMuted,
      selectedColor: AppColors.indigo.withValues(alpha: isDark ? 0.42 : 0.16),
      side: BorderSide(color: p.borderStrong),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: p.textPrimary,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surfaceMuted,
      hintStyle: TextStyle(color: p.textMuted, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.indigoAccent, width: 1.5),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.surfaceHighlight,
      contentTextStyle: TextStyle(color: p.textPrimary, fontSize: 13),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.borderStrong),
      ),
    ),
    dividerColor: p.divider,
  );
}

ThemeData buildAppTheme() => _buildThemeFromPalette(AppPalette.dark);

ThemeData buildLightTheme() => _buildThemeFromPalette(AppPalette.light);
