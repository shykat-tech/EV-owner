import 'package:material_ui/material_ui.dart';

import 'app_accent.dart';
import 'app_colors.dart';
import 'app_spacing.dart';

/// Builds the app's [ThemeData]: colours, text styles and the default look
/// of Material widgets (buttons, cards, app bar, bottom bar...).
///
/// Set once in main.dart. Every widget below reads it with `Theme.of(context)`.
class AppTheme {
  AppTheme._();

  // Font family names: must match the `family:` names in pubspec.yaml.
  static const String serif = 'PlayfairDisplay';
  static const String sans = 'Inter';
  static const List<String> banglaFallback = ['NotoSansBengali'];

  /// The type scale. Serif for big headlines, sans-serif for everything else.
  static const TextTheme _textTheme = TextTheme(
    // Big serif headlines (greeting, screen heroes).
    displayLarge: TextStyle(
      fontFamily: serif,
      fontSize: 48,
      fontWeight: FontWeight.w700,
      height: 1.1,
    ),
    displayMedium: TextStyle(
      fontFamily: serif,
      fontSize: 40,
      fontWeight: FontWeight.w700,
      height: 1.1,
    ),
    displaySmall: TextStyle(
      fontFamily: serif,
      fontSize: 32,
      fontWeight: FontWeight.w600,
      height: 1.15,
    ),
    headlineLarge: TextStyle(
      fontFamily: serif,
      fontSize: 28,
      fontWeight: FontWeight.w600,
    ),
    headlineMedium: TextStyle(
      fontFamily: serif,
      fontSize: 24,
      fontWeight: FontWeight.w600,
    ),
    headlineSmall: TextStyle(
      fontFamily: serif,
      fontSize: 20,
      fontWeight: FontWeight.w600,
    ),
    // Everything else: sans-serif.
    titleLarge: TextStyle(
      fontFamily: sans,
      fontSize: 20,
      fontWeight: FontWeight.w600,
    ),
    titleMedium: TextStyle(
      fontFamily: sans,
      fontSize: 16,
      fontWeight: FontWeight.w600,
    ),
    titleSmall: TextStyle(
      fontFamily: sans,
      fontSize: 14,
      fontWeight: FontWeight.w500,
    ),
    bodyLarge: TextStyle(
      fontFamily: sans,
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 1.5,
    ),
    bodyMedium: TextStyle(
      fontFamily: sans,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.45,
    ),
    bodySmall: TextStyle(
      fontFamily: sans,
      fontSize: 12,
      fontWeight: FontWeight.w400,
    ),
    labelLarge: TextStyle(
      fontFamily: sans,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.2,
    ),
    labelMedium: TextStyle(
      fontFamily: sans,
      fontSize: 12,
      fontWeight: FontWeight.w500,
    ),
    labelSmall: TextStyle(
      fontFamily: sans,
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.5,
    ),
  );

  /// The dark theme. [accentSource] is the owner's car colour: the whole
  /// accent palette (highlights, gradients) is made from it.
  static ThemeData dark({Color accentSource = AppColors.defaultAccent}) {
    final accent = AppAccent.fromCarColour(accentSource);

    final colorScheme = ColorScheme.dark(
      primary: accent.base,
      onPrimary: accent.onAccent,
      secondary: accent.light,
      onSecondary: accent.onAccent,
      surface: AppColors.background,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.surfaceHigh,
      outline: AppColors.glassBorder,
      outlineVariant: AppColors.glassBorder,
      error: AppColors.sos,
      onError: AppColors.onSos,
    );

    // Same text styles, plus: default text colour, and Bangla fallback font
    // (if a character isn't in Inter/Playfair, Flutter tries NotoSansBengali).
    final textTheme = _textTheme.apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
      fontFamilyFallback: banglaFallback,
    );

    return ThemeData(
      colorScheme: colorScheme,
      // Our own theme section: read with AppAccent.of(context).
      extensions: [accent],
      scaffoldBackgroundColor: AppColors.background,
      textTheme: textTheme,
      fontFamily: sans,

      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall,
      ),

      // Main buttons: white pills with dark text (like the references).
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.pill,
          foregroundColor: AppColors.onPill,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          textStyle: textTheme.labelLarge,
          shape: const StadiumBorder(), // pill shape
        ),
      ),

      cardTheme: CardThemeData(
        color: AppColors.glass,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: const BorderSide(color: AppColors.glassBorder),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceHigh,
        contentTextStyle: textTheme.bodyMedium,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),

      dividerTheme: const DividerThemeData(color: AppColors.glassBorder),

      // Text fields: glass fill, rounded, accent border when focused.
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.glass,
        contentPadding: const EdgeInsets.all(AppSpacing.md),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.textSecondary,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.textSecondary,
        ),
        border: _inputBorder(AppColors.glassBorder),
        enabledBorder: _inputBorder(AppColors.glassBorder),
        focusedBorder: _inputBorder(accent.base, width: 1.5),
        errorBorder: _inputBorder(AppColors.sos),
        focusedErrorBorder: _inputBorder(AppColors.sos, width: 1.5),
      ),

      // Choice chips (brand / model pickers): glass pills, accent when picked.
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.glass,
        selectedColor: accent.base.withValues(alpha: 0.35),
        side: const BorderSide(color: AppColors.glassBorder),
        shape: const StadiumBorder(),
        labelStyle: textTheme.labelLarge,
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
      ),
    );
  }

  /// Rounded outline for text fields, in the given colour.
  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
