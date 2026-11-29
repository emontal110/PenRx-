import 'package:flutter/material.dart';

class AppColors {
  static const Color primaryEmerald = Color(0xFF10B981);
  static const Color primaryEmeraldLight = Color(0xFF059669);
  static const Color accentCyan = Color(0xFF06B6D4);
  static const Color accentCyanLight = Color(0xFF0284C7);
  static const Color vipGold = Color(0xFFF59E0B);
  static const Color dangerRose = Color(0xFFF43F5E);
  static const Color indigoGlow = Color(0xFF6366F1);

  // Dark constants (for backwards compatibility)
  static const Color bgDeep = Color(0xFF060A12);
  static const Color bgSurface = Color(0xFF0D1526);
  static const Color bgElevated = Color(0xFF131E35);
  static const Color bgGlass = Color(0xCC111C30);
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);
  static const Color borderSubtle = Color(0xFF1E293B);
}

/// ظ„ظˆط­ط© ط§ظ„ط£ظ„ظˆط§ظ† ط§ظ„ط¯ظٹظ†ط§ظ…ظٹظƒظٹط© ط§ظ„ظ…طھظƒظٹظپط© طھظ„ظ‚ط§ط¦ظٹط§ظ‹ ط¨ظٹظ† ط§ظ„ظˆط¶ط¹ ط§ظ„ظ„ظٹظ„ظٹ ط§ظ„ظپط§ط®ط± ظˆط§ظ„ظˆط¶ط¹ ط§ظ„ظ†ظ‡ط§ط±ظٹ ط§ظ„ط·ط¨ظٹ ط§ظ„ظ†ظ‚ظٹ ط¨ط¯ظˆظ† ط£ظٹ ط£ط®ط·ط§ط، طھط¨ط§ظٹظ†
class AppPalette {
  final bool isDark;
  final Color bgDeep;
  final Color bgSurface;
  final Color bgElevated;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color borderSubtle;
  final Color primaryEmerald;
  final Color accentCyan;
  final List<Color> heroBannerGradient;

  const AppPalette({
    required this.isDark,
    required this.bgDeep,
    required this.bgSurface,
    required this.bgElevated,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.borderSubtle,
    required this.primaryEmerald,
    required this.accentCyan,
    required this.heroBannerGradient,
  });

  static const AppPalette dark = AppPalette(
    isDark: true,
    bgDeep: Color(0xFF060A12),
    bgSurface: Color(0xFF0D1526),
    bgElevated: Color(0xFF131E35),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFF94A3B8),
    textMuted: Color(0xFF64748B),
    borderSubtle: Color(0xFF1E293B),
    primaryEmerald: Color(0xFF10B981),
    accentCyan: Color(0xFF06B6D4),
    heroBannerGradient: [Color(0xFF0D233A), Color(0xFF0A1628)],
  );

  static const AppPalette light = AppPalette(
    isDark: false,
    bgDeep: Color(0xFFF6F8FB),
    bgSurface: Color(0xFFFFFFFF),
    bgElevated: Color(0xFFF1F5F9),
    textPrimary: Color(0xFF1E3A5F),
    textSecondary: Color(0xFF52627A),
    textMuted: Color(0xFF64748B),
    borderSubtle: Color(0xFFDCE3EE),
    primaryEmerald: Color(0xFF1E3A5F),
    accentCyan: Color(0xFFD4AF37),
    heroBannerGradient: [Color(0xFFEEF3FA), Color(0xFFFCF6E3)],
  );

  static AppPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

class AppTheme {
  /// 1. ط§ظ„ظˆط¶ط¹ ط§ظ„ظ„ظٹظ„ظٹ ط§ظ„ظپط§ط®ط± (Luxury Dark Mode)
  static ThemeData get darkLuxuryTheme {
    const p = AppPalette.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: p.bgDeep,
      primaryColor: p.primaryEmerald,
      fontFamily: 'NotoSansArabic',
      colorScheme: ColorScheme.dark(
        primary: p.primaryEmerald,
        secondary: p.accentCyan,
        tertiary: AppColors.vipGold,
        surface: p.bgSurface,
        error: AppColors.dangerRose,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: p.textPrimary,
      ),
      cardTheme: CardThemeData(
        color: p.bgSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.borderSubtle, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.bgElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.primaryEmerald, width: 1.6),
        ),
        hintStyle: TextStyle(color: p.textMuted, fontSize: 13),
        labelStyle: TextStyle(color: p.textSecondary, fontSize: 13),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.primaryEmerald,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, fontFamily: 'NotoSansArabic'),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.textPrimary,
          side: BorderSide(color: p.borderSubtle),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, fontFamily: 'NotoSansArabic'),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 66,
        backgroundColor: p.bgSurface,
        indicatorColor: p.primaryEmerald.withValues(alpha: 0.18),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? p.primaryEmerald : p.textSecondary,
            size: selected ? 23 : 21,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 10.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? p.primaryEmerald : p.textSecondary,
          );
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: p.borderSubtle),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.bgSurface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.bgElevated,
        contentTextStyle: TextStyle(color: p.textPrimary, fontFamily: 'NotoSansArabic', fontWeight: FontWeight.w700),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerColor: p.borderSubtle,
    );
  }

  /// 2. ط§ظ„ظˆط¶ط¹ ط§ظ„ظ†ظ‡ط§ط±ظٹ ط§ظ„ظ…ظ„ظƒظٹ (Royal Navy & Gold Light Mode - FurniFlow)
  static ThemeData get lightClinicalTheme {
    const p = AppPalette.light;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: p.bgDeep,
      primaryColor: p.primaryEmerald,
      fontFamily: 'NotoSansArabic',
      colorScheme: ColorScheme.light(
        primary: p.primaryEmerald,
        secondary: p.accentCyan,
        tertiary: const Color(0xFFD4AF37),
        surface: p.bgSurface,
        error: AppColors.dangerRose,
        onPrimary: Colors.white,
        onSecondary: const Color(0xFF0F2038),
        onSurface: p.textPrimary,
      ),
      cardTheme: CardThemeData(
        color: p.bgSurface,
        elevation: 2,
        shadowColor: const Color(0x140F172A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.borderSubtle, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.bgElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.primaryEmerald, width: 1.6),
        ),
        hintStyle: TextStyle(color: p.textMuted, fontSize: 13),
        labelStyle: TextStyle(color: p.textSecondary, fontSize: 13),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.primaryEmerald,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, fontFamily: 'NotoSansArabic'),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.textPrimary,
          side: BorderSide(color: p.borderSubtle),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, fontFamily: 'NotoSansArabic'),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 66,
        backgroundColor: p.bgSurface,
        indicatorColor: p.primaryEmerald.withValues(alpha: 0.18),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? p.primaryEmerald : p.textSecondary,
            size: selected ? 23 : 21,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 10.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? p.primaryEmerald : p.textSecondary,
          );
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: p.borderSubtle),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.bgSurface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.bgElevated,
        contentTextStyle: TextStyle(color: p.textPrimary, fontFamily: 'NotoSansArabic', fontWeight: FontWeight.w700),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerColor: p.borderSubtle,
    );
  }
}
