import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Builds Material 3 light/dark themes. The font family depends on the
/// locale: Tajawal (fallback Cairo) for Arabic, Inter for English.
abstract final class AppTheme {
  static const double radius = 14;

  static ThemeData light(Locale locale) => _build(
        locale: locale,
        brightness: Brightness.light,
        background: AppColors.lightBackground,
        card: AppColors.lightCard,
        primary: AppColors.lightPrimary,
        onPrimary: Colors.white,
        accent: AppColors.lightAccent,
        text: AppColors.lightText,
        mutedText: AppColors.lightMutedText,
        border: AppColors.lightBorder,
        status: StatusColors.light,
      );

  static ThemeData dark(Locale locale) => _build(
        locale: locale,
        brightness: Brightness.dark,
        background: AppColors.darkBackground,
        card: AppColors.darkCard,
        primary: AppColors.darkPrimary,
        onPrimary: AppColors.darkBackground,
        accent: AppColors.darkAccent,
        text: AppColors.darkText,
        mutedText: AppColors.darkMutedText,
        border: AppColors.darkBorder,
        status: StatusColors.dark,
      );

  static TextTheme _textTheme(Locale locale, TextTheme base) {
    if (locale.languageCode == 'ar') {
      final TextTheme tajawal = GoogleFonts.tajawalTextTheme(base);
      final String? cairo = GoogleFonts.cairo().fontFamily;
      return cairo == null
          ? tajawal
          : tajawal.apply(fontFamilyFallback: <String>[cairo]);
    }
    return GoogleFonts.interTextTheme(base);
  }

  static ThemeData _build({
    required Locale locale,
    required Brightness brightness,
    required Color background,
    required Color card,
    required Color primary,
    required Color onPrimary,
    required Color accent,
    required Color text,
    required Color mutedText,
    required Color border,
    required StatusColors status,
  }) {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
    ).copyWith(
      primary: primary,
      onPrimary: onPrimary,
      secondary: accent,
      onSecondary: AppColors.lightText,
      tertiary: accent,
      surface: card,
      onSurface: text,
      onSurfaceVariant: mutedText,
      outline: border,
      outlineVariant: border,
    );

    final ThemeData base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
    );

    final TextTheme textTheme = _textTheme(locale, base.textTheme).apply(
      bodyColor: text,
      displayColor: text,
    );

    final OutlineInputBorder inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius - 4),
      borderSide: BorderSide(color: border),
    );

    return base.copyWith(
      scaffoldBackgroundColor: background,
      canvasColor: background,
      textTheme: textTheme,
      dividerColor: border,
      extensions: <ThemeExtension<dynamic>>[status],
      appBarTheme: AppBarThemeData(
        backgroundColor: card,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        shape: Border(bottom: BorderSide(color: border)),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: border),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: background,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(borderSide: BorderSide(color: primary, width: 1.6)),
        errorBorder: inputBorder.copyWith(borderSide: BorderSide(color: status.rejected)),
        focusedErrorBorder:
            inputBorder.copyWith(borderSide: BorderSide(color: status.rejected, width: 1.6)),
        labelStyle: TextStyle(color: mutedText),
        hintStyle: TextStyle(color: mutedText.withValues(alpha: 0.7)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: const Size(64, 48),
          textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius - 4)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius - 4)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primary),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          side: BorderSide(color: border),
          selectedBackgroundColor: primary.withValues(alpha: 0.12),
          selectedForegroundColor: primary,
          foregroundColor: mutedText,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius - 4)),
      ),
    );
  }
}
