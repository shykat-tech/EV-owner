import 'package:material_ui/material_ui.dart';

import 'app_accent.dart';
import 'app_colors.dart';
import 'app_icons.dart';
import 'app_spacing.dart';
import '../widgets/app_backdrop.dart';
import '../widgets/glass_nav_icon.dart';

/// Builds the app's [ThemeData]: colours, text styles and the default look
/// of every widget (buttons, cards, inputs, sheets, page transitions).
///
/// The goal is Apple-level polish on Android: two typefaces used with
/// care (Sora for headings, Inter for reading), continuous corners, hairline borders, no Material ink ripples,
/// iOS-style page transitions and bouncy scrolling.
class AppTheme {
  AppTheme._();

  // Font family names: must match the `family:` names in pubspec.yaml.
  /// Inter: body text, labels, buttons, row titles (made for reading).
  static const String sans = 'Inter';

  /// Sora: headings and big numbers (geometric, a bit wider: character).
  static const String display = 'Sora';
  static const List<String> banglaFallback = ['NotoSansBengali'];

  /// Two typefaces on Apple's type scale: Sora for display, headline and
  /// titleLarge (see [_withDisplayFont]), Inter for everything else. Big sizes get NEGATIVE letter spacing (tight,
  /// like iPhone large titles), small sizes slightly positive (airy).
  static const TextTheme _textTheme = TextTheme(
    // Hero numbers ("৳2,350", the trip clock).
    displayLarge: TextStyle(
      fontSize: 56,
      fontWeight: FontWeight.w600,
      letterSpacing: -1.6,
      height: 1.05,
    ),
    displayMedium: TextStyle(
      fontSize: 44,
      fontWeight: FontWeight.w600,
      letterSpacing: -1.2,
      height: 1.08,
    ),
    // "Large Title": screen titles and big questions.
    displaySmall: TextStyle(
      fontSize: 34,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.8,
      height: 1.12,
    ),
    headlineLarge: TextStyle(
      fontSize: 30,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.6,
      height: 1.15,
    ),
    // "Title 1"
    headlineMedium: TextStyle(
      fontSize: 26,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.5,
      height: 1.18,
    ),
    // "Title 2"
    headlineSmall: TextStyle(
      fontSize: 21,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.35,
      height: 1.22,
    ),
    // "Title 3"
    titleLarge: TextStyle(
      fontSize: 19,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
      height: 1.25,
    ),
    // "Headline": row titles.
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.2,
      height: 1.3,
    ),
    titleSmall: TextStyle(
      fontSize: 14.5,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
      height: 1.3,
    ),
    // "Body"
    bodyLarge: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w400,
      letterSpacing: -0.2,
      height: 1.45,
    ),
    // "Callout / Subheadline"
    bodyMedium: TextStyle(
      fontSize: 14.5,
      fontWeight: FontWeight.w400,
      letterSpacing: -0.1,
      height: 1.4,
    ),
    // "Footnote"
    bodySmall: TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      height: 1.35,
    ),
    // Buttons.
    labelLarge: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
    ),
    labelMedium: TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
    ),
    // "Caption": small caps labels (screens add extra letter spacing).
    labelSmall: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.3,
    ),
  );

  /// Puts Sora on the headline styles: display (hero numbers, large
  /// titles), headline (titles) and titleLarge. The smaller titles stay
  /// Inter: Sora is wide, and rows read better in Inter at 14–16 px.
  static TextTheme _withDisplayFont(TextTheme t) {
    TextStyle? sora(TextStyle? style) => style?.copyWith(fontFamily: display);
    return t.copyWith(
      displayLarge: sora(t.displayLarge),
      displayMedium: sora(t.displayMedium),
      displaySmall: sora(t.displaySmall),
      headlineLarge: sora(t.headlineLarge),
      headlineMedium: sora(t.headlineMedium),
      headlineSmall: sora(t.headlineSmall),
      titleLarge: sora(t.titleLarge),
    );
  }

  /// The dark theme: monochrome, with silver as the accent.
  static ThemeData dark() {
    const accent = AppAccent.mono;

    final colorScheme = ColorScheme.dark(
      primary: accent.base,
      onPrimary: accent.onAccent,
      secondary: accent.light,
      onSecondary: accent.onAccent,
      tertiary: AppColors.warning,
      surface: AppColors.background,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      surfaceContainerLowest: AppColors.background,
      surfaceContainerLow: AppColors.surface,
      surfaceContainer: AppColors.surface,
      // Material draws dialogs, date pickers and menus with these, so
      // they're OPAQUE (the glass tokens are for our own cards only).
      surfaceContainerHigh: AppColors.surfaceRaised,
      surfaceContainerHighest: AppColors.surfaceRaised,
      outline: AppColors.glassBorder,
      outlineVariant: AppColors.hairline,
      // "error" is monochrome too (form errors, delete swipes, expired):
      // bright white on dark. SOS uses AppColors.sos directly.
      error: AppColors.textPrimary,
      onError: AppColors.onPill,
    );

    // Same text styles, plus: Inter everywhere, default text colour, and
    // the Bangla fallback (a character missing from the font, like ৳, is
    // taken from NotoSansBengali). Then Sora for the big styles.
    final textTheme = _withDisplayFont(
      _textTheme.apply(
        fontFamily: sans,
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
        fontFamilyFallback: banglaFallback,
      ),
    );

    // The iOS page transition (slide in from the right, previous page
    // moves a bit left and darkens, edge-swipe to go back), used on
    // Android too. We borrow it from the theme's default iOS builder.
    final iosTransition =
        const PageTransitionsTheme().builders[TargetPlatform.iOS]!;

    return ThemeData(
      colorScheme: colorScheme,
      // Our own theme section: read with AppAccent.of(context).
      extensions: const [accent],
      // Screens are see-through: every page sits on the AppBackdrop
      // (added by the page transition below), so the glow shows.
      scaffoldBackgroundColor: Colors.transparent,
      // The tone's base colour: also makes the theme differ per tone, so
      // everything rebuilds when the owner switches it.
      canvasColor: AppColors.backdropBase,
      textTheme: textTheme,
      fontFamily: sans,

      // No Material ink ripples: a quiet highlight while pressed, like iOS.
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: AppColors.pressed,
      hoverColor: Colors.transparent,

      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: _OnBackdrop(iosTransition),
        },
      ),

      iconTheme: const IconThemeData(color: AppColors.textPrimary, size: 22),

      // Every back / close button in the app: iOS chevron and xmark.
      // Every Back / Close button: a translucent glass circle, like the
      // tab bar (GlassNavIcon), with the iOS chevron or ×.
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (context) =>
            const GlassNavIcon(icon: AppIcons.chevronLeft),
        closeButtonIconBuilder: (context) =>
            const GlassNavIcon(icon: AppIcons.close, iconSize: 18),
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent, // the backdrop shows
        // The back circle (40 px) centred in 16 + 40 + 16: its left edge
        // lines up with the pages' 16 px content padding.
        leadingWidth: AppSpacing.md * 2 + GlassNavIcon.size,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true, // like iOS navigation bars
        titleTextStyle: textTheme.titleMedium,
        iconTheme: const IconThemeData(color: AppColors.textPrimary, size: 22),
      ),

      // Main buttons: white capsules with near-black text.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.pill,
          foregroundColor: AppColors.onPill,
          disabledBackgroundColor: AppColors.surfaceHighest,
          disabledForegroundColor: AppColors.textTertiary,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          textStyle: textTheme.labelLarge,
          shape: const StadiumBorder(),
          elevation: 0,
        ),
      ),

      // Secondary buttons: a hairline capsule.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          minimumSize: const Size(64, 52),
          textStyle: textTheme.labelLarge,
          shape: const StadiumBorder(),
          side: const BorderSide(color: AppColors.hairline),
        ),
      ),

      // Text buttons: bright text, no background.
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent.base,
          textStyle: textTheme.labelLarge,
          shape: const StadiumBorder(),
        ),
      ),

      cardTheme: CardThemeData(
        color: AppColors.surfaceHigh,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: AppShapes.continuous(AppRadius.lg), // no border
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surface, // opaque: sits over content
        modalBackgroundColor: AppColors.surface,
        shape: AppShapes.sheet,
        showDragHandle: true,
        dragHandleColor: AppColors.textTertiary,
        elevation: 0,
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surface,
        contentTextStyle: textTheme.bodyMedium,
        actionTextColor: accent.base,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: AppShapes.continuous(AppRadius.md),
      ),

      tooltipTheme: TooltipThemeData(
        decoration: ShapeDecoration(
          color: AppColors.surface,
          shape: AppShapes.continuous(AppRadius.sm),
        ),
        textStyle: textTheme.labelMedium,
      ),

      // Progress and live values: the light blue (accent 2).
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.live,
        linearTrackColor: AppColors.surfaceHighest,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.live,
        inactiveTrackColor: AppColors.surfaceHighest,
        thumbColor: AppColors.pill,
        overlayColor: Colors.transparent,
        // The bubble above the thumb while dragging ("75%"): light, with
        // dark text, so it reads on the dark page.
        valueIndicatorColor: AppColors.pill,
        valueIndicatorTextStyle: TextStyle(
          color: AppColors.onPill,
          fontWeight: FontWeight.w600,
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: AppShapes.continuous(
          AppRadius.xl,
          side: const BorderSide(color: AppColors.cardEdge, width: 0.8),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium,
      ),

      // The calendar (showDatePicker): opaque slate, a white circle for
      // the chosen day, today ringed in light blue.
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: AppShapes.continuous(
          AppRadius.xl,
          side: const BorderSide(color: AppColors.cardEdge, width: 0.8),
        ),
        headerBackgroundColor: AppColors.surfaceRaised,
        headerForegroundColor: AppColors.textPrimary,
        headerHelpStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.textSecondary,
        ),
        headerHeadlineStyle: textTheme.headlineMedium,
        weekdayStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.textTertiary,
        ),
        dayStyle: textTheme.bodyMedium,
        dayForegroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onPill
              : states.contains(WidgetState.disabled)
              ? AppColors.textTertiary
              : AppColors.textPrimary,
        ),
        dayBackgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.pill
              : Colors.transparent,
        ),
        todayForegroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onPill
              : AppColors.live,
        ),
        todayBackgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.pill
              : Colors.transparent,
        ),
        todayBorder: BorderSide(color: AppColors.live),
        yearForegroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onPill
              : AppColors.textPrimary,
        ),
        yearBackgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.pill
              : Colors.transparent,
        ),
        dividerColor: AppColors.hairline,
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: AppColors.textSecondary,
        ),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
        ),
      ),

      // Switches: a light-blue track when on, graphite when off, a white
      // thumb, no outline (iOS-like).
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(AppColors.pill),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.live
              : AppColors.surfaceHighest,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),

      dividerTheme: const DividerThemeData(
        color: AppColors.hairline,
        thickness: 0.5,
        space: 0.5,
      ),

      // Text fields: a soft filled box, a white edge when focused.
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.surfaceHigh,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.textSecondary,
        ),
        floatingLabelStyle: textTheme.bodySmall?.copyWith(color: accent.base),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.textTertiary,
        ),
        border: _inputBorder(AppColors.glassBorder),
        enabledBorder: _inputBorder(AppColors.glassBorder),
        focusedBorder: _inputBorder(accent.base, width: 1.2),
        errorBorder: _inputBorder(AppColors.textPrimary),
        focusedErrorBorder: _inputBorder(AppColors.textPrimary, width: 1.2),
      ),

      // Chips (brand pickers, suggestions): quiet capsules; the selected
      // one gets a white edge and a light tint.
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceHigh,
        selectedColor: accent.base.withValues(alpha: 0.16),
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected)
                ? accent.base
                : AppColors.glassBorder,
            width: states.contains(WidgetState.selected) ? 1 : 0.6,
          ),
        ),
        shape: const StadiumBorder(),
        labelStyle: textTheme.labelLarge,
        iconTheme: IconThemeData(color: accent.base, size: 18),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
      ),
    );
  }

  /// Rounded outline for text fields, in the given colour.
  static OutlineInputBorder _inputBorder(Color color, {double width = 0.6}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}

/// iOS-feel scrolling everywhere: lists bounce at their ends instead of
/// showing Android's stretch/glow effect.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child; // no glow / stretch: the bounce is the feedback
}

/// Wraps another page transition and puts the [AppBackdrop] behind the
/// page. Pages are see-through (transparent Scaffolds), so without this
/// the page underneath would show through while the new one slides in.
class _OnBackdrop extends PageTransitionsBuilder {
  const _OnBackdrop(this.inner);

  final PageTransitionsBuilder inner;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return inner.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      AppBackdrop(child: child),
    );
  }
}
