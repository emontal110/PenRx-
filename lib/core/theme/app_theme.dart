import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// منسّق تلقائي لقياس الضغط يضيف علامة / تلقائياً بين الرقمين (مثلاً 12080 -> 120/80 أو 9060 -> 90/60)
class BloodPressureSlashFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cleaned = newValue.text.replaceAll(RegExp(r'[^0-9/]'), '');
    if (cleaned.isEmpty) {
      return const TextEditingValue(text: '');
    }

    String formatted;
    if (cleaned.contains('/')) {
      final parts = cleaned.split('/');
      final left = parts[0].length > 3 ? parts[0].substring(0, 3) : parts[0];
      final rightRaw = parts.sublist(1).join('');
      final right = rightRaw.length > 3 ? rightRaw.substring(0, 3) : rightRaw;
      formatted = '$left/$right';
    } else {
      final digits = cleaned;
      if (digits.length <= 2) {
        formatted = digits;
      } else if (digits.length == 3) {
        // إذا بدأ بـ 1 أو 2 غالباً الانقباضي 3 أرقام (مثل 120)، وإلا رقمين (مثل 90/6)
        if (digits.startsWith('1') || digits.startsWith('2')) {
          formatted = digits;
        } else {
          formatted = '${digits.substring(0, 2)}/${digits.substring(2)}';
        }
      } else {
        final splitAt = (digits.startsWith('1') || digits.startsWith('2')) ? 3 : 2;
        final left = digits.substring(0, splitAt);
        final rest = digits.substring(splitAt);
        final right = rest.length > 3 ? rest.substring(0, 3) : rest;
        formatted = '$left/$right';
      }
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class AppColors {
  static const Color primaryEmerald = Color(0xFF10B981);
  static const Color primaryEmeraldLight = Color(0xFF059669);
  static const Color accentCyan = Color(0xFF06B6D4);
  static const Color accentCyanLight = Color(0xFF0284C7);
  static const Color royalNavy = Color(0xFF1E3A5F);
  static const Color royalNavyDark = Color(0xFF132843);
  static const Color royalGold = Color(0xFFD4AF37);
  static const Color royalGoldDark = Color(0xFF9A7412);
  static const Color vipGold = Color(0xFFD4AF37);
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

/// لوحة الألوان الديناميكية المتكيفة تلقائياً بين الوضع الليلي الفاخر والوضع النهاري الملكي (الذهبي الملكي مع الكحلي)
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
  final Color royalGold;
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
    required this.royalGold,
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
    royalGold: Color(0xFFF59E0B),
    heroBannerGradient: [Color(0xFF0D233A), Color(0xFF0A1628)],
  );

  /// الوضع النهاري الموحد: الذهبي الملكي (#D4AF37) مع الكحلي الملكي (#1E3A5F)
  static const AppPalette light = AppPalette(
    isDark: false,
    bgDeep: Color(0xFFF6F8FB),
    bgSurface: Color(0xFFFFFFFF),
    bgElevated: Color(0xFFEEF3FA),
    textPrimary: Color(0xFF1E3A5F),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF64748B),
    borderSubtle: Color(0xFFDCE3EE),
    primaryEmerald: Color(0xFF1E3A5F),
    accentCyan: Color(0xFFD4AF37),
    royalGold: Color(0xFFD4AF37),
    heroBannerGradient: [Color(0xFFEEF3FA), Color(0xFFFCF6E3)],
  );

  static AppPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

class AppTheme {
  static const List<String> _arabicFallbacks = ['NotoSansArabic', 'Segoe UI', 'Roboto'];

  static TextStyle _cairoStyle({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
  }) {
    return GoogleFonts.cairo(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
    ).copyWith(fontFamilyFallback: _arabicFallbacks);
  }

  static TextTheme _buildUnifiedArabicTextTheme(TextTheme base, Color primaryText, Color secondaryText) {
    final cairoTheme = GoogleFonts.cairoTextTheme(base);
    TextStyle? patch(TextStyle? s, Color c) =>
        s?.copyWith(color: c, fontFamilyFallback: _arabicFallbacks);
    return cairoTheme.copyWith(
      displayLarge: patch(cairoTheme.displayLarge, primaryText),
      displayMedium: patch(cairoTheme.displayMedium, primaryText),
      displaySmall: patch(cairoTheme.displaySmall, primaryText),
      headlineLarge: patch(cairoTheme.headlineLarge, primaryText),
      headlineMedium: patch(cairoTheme.headlineMedium, primaryText),
      headlineSmall: patch(cairoTheme.headlineSmall, primaryText),
      titleLarge: patch(cairoTheme.titleLarge, primaryText),
      titleMedium: patch(cairoTheme.titleMedium, primaryText),
      titleSmall: patch(cairoTheme.titleSmall, primaryText),
      bodyLarge: patch(cairoTheme.bodyLarge, primaryText),
      bodyMedium: patch(cairoTheme.bodyMedium, primaryText),
      bodySmall: patch(cairoTheme.bodySmall, secondaryText),
      labelLarge: patch(cairoTheme.labelLarge, primaryText),
      labelMedium: patch(cairoTheme.labelMedium, secondaryText),
      labelSmall: patch(cairoTheme.labelSmall, secondaryText),
    );
  }

  /// 1. الوضع الليلي الفاخر (Luxury Dark Mode)
  static ThemeData get darkLuxuryTheme {
    const p = AppPalette.dark;
    final base = ThemeData.dark(useMaterial3: true);
    final textTheme = _buildUnifiedArabicTextTheme(base.textTheme, p.textPrimary, p.textSecondary);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: p.bgDeep,
      primaryColor: p.primaryEmerald,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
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
      appBarTheme: AppBarTheme(
        backgroundColor: p.bgSurface,
        foregroundColor: p.textPrimary,
        elevation: 0,
        titleTextStyle: _cairoStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.textPrimary),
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
        hintStyle: _cairoStyle(color: p.textMuted, fontSize: 13),
        labelStyle: _cairoStyle(color: p.textSecondary, fontSize: 13),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.primaryEmerald,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: _cairoStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.textPrimary,
          side: BorderSide(color: p.borderSubtle),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: _cairoStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primaryEmerald,
          textStyle: _cairoStyle(fontWeight: FontWeight.w700, fontSize: 13),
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
          return _cairoStyle(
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
        contentTextStyle: _cairoStyle(color: p.textPrimary, fontWeight: FontWeight.w700),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerColor: p.borderSubtle,
    );
  }

  /// 2. الوضع النهاري الملكي الموحد (الذهبي الملكي #D4AF37 مع الكحلي الملكي #1E3A5F)
  static ThemeData get lightClinicalTheme {
    const p = AppPalette.light;
    final base = ThemeData.light(useMaterial3: true);
    final textTheme = _buildUnifiedArabicTextTheme(base.textTheme, p.textPrimary, p.textSecondary);
    return base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: p.bgDeep,
      primaryColor: p.primaryEmerald,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      colorScheme: ColorScheme.light(
        primary: AppColors.royalNavy,
        secondary: AppColors.royalGold,
        tertiary: AppColors.royalGoldDark,
        surface: p.bgSurface,
        error: AppColors.dangerRose,
        onPrimary: Colors.white,
        onSecondary: AppColors.royalNavyDark,
        onSurface: p.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.bgSurface,
        foregroundColor: AppColors.royalNavy,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: _cairoStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.royalNavy),
      ),
      cardTheme: CardThemeData(
        color: p.bgSurface,
        elevation: 2,
        shadowColor: const Color(0x141E3A5F),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppColors.royalGold.withValues(alpha: 0.35), width: 1),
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
          borderSide: const BorderSide(color: AppColors.royalGold, width: 1.8),
        ),
        hintStyle: _cairoStyle(color: p.textMuted, fontSize: 13),
        labelStyle: _cairoStyle(color: p.textSecondary, fontSize: 13),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.royalNavy,
          foregroundColor: Colors.white,
          elevation: 1,
          shadowColor: AppColors.royalNavy.withValues(alpha: 0.25),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: AppColors.royalGold.withValues(alpha: 0.55), width: 1),
          ),
          textStyle: _cairoStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.royalNavy,
          side: BorderSide(color: AppColors.royalGold.withValues(alpha: 0.65), width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: _cairoStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.royalNavy,
          textStyle: _cairoStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.royalGold;
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.royalNavy;
          return p.borderSubtle;
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.bgElevated,
        selectedColor: AppColors.royalNavy,
        labelStyle: _cairoStyle(color: p.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w700),
        secondaryLabelStyle: _cairoStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700),
        side: BorderSide(color: p.borderSubtle),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 66,
        backgroundColor: p.bgSurface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.royalGold.withValues(alpha: 0.22),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppColors.royalNavy : p.textSecondary,
            size: selected ? 23 : 21,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return _cairoStyle(
            fontSize: 10.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? AppColors.royalNavy : p.textSecondary,
          );
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.bgSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: AppColors.royalGold.withValues(alpha: 0.5)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.bgSurface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.royalNavy,
        contentTextStyle: _cairoStyle(color: Colors.white, fontWeight: FontWeight.w700),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerColor: p.borderSubtle,
    );
  }
}
