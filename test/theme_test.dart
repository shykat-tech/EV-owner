import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:ev_club/theme/app_accent.dart';
import 'package:ev_club/theme/app_colors.dart';
import 'package:ev_club/theme/app_theme.dart';
import 'package:ev_club/data/badge_catalog.dart';
import 'package:ev_club/widgets/badge_medal.dart';

void main() {
  test('Monochrome: the accent is silver for everyone', () {
    final theme = AppTheme.dark();

    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.primary, AppColors.accent);
    expect(theme.extension<AppAccent>(), AppAccent.mono);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
  });

  test('Red is only for SOS: no theme colour is red', () {
    final scheme = AppTheme.dark().colorScheme;
    for (final colour in [
      scheme.primary,
      scheme.secondary,
      scheme.tertiary,
      scheme.error,
    ]) {
      expect(colour, isNot(AppColors.sos));
    }
  });

  test('Sora for headings, Inter for reading, tight big titles', () {
    final textTheme = AppTheme.dark().textTheme;

    // Headings and big numbers: Sora.
    expect(textTheme.displayLarge?.fontFamily, AppTheme.display);
    expect(textTheme.displaySmall?.fontFamily, AppTheme.display);
    expect(textTheme.headlineMedium?.fontFamily, AppTheme.display);
    expect(textTheme.titleLarge?.fontFamily, AppTheme.display);
    // Row titles, body, labels: Inter.
    expect(textTheme.titleMedium?.fontFamily, AppTheme.sans);
    expect(textTheme.bodyMedium?.fontFamily, AppTheme.sans);
    expect(textTheme.labelLarge?.fontFamily, AppTheme.sans);
    // Both keep the Bangla fallback (for ৳ and Bangla text).
    expect(textTheme.bodyMedium?.fontFamilyFallback, AppTheme.banglaFallback);
    expect(textTheme.displaySmall?.fontFamilyFallback, AppTheme.banglaFallback);
    // Large titles are set tight, like Apple's.
    expect(textTheme.displaySmall!.letterSpacing, lessThan(0));
  });

  testWidgets('A badge medal shows its engraving', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: BadgeMedal(badge: BadgeCatalog.distance[2], unlocked: true),
        ),
      ),
    );

    expect(find.text('1K'), findsOneWidget);
    expect(find.text('KM'), findsOneWidget);
  });

  testWidgets('A badge medal has one clear label for TalkBack', (tester) async {
    final semantics = tester.ensureSemantics(); // turn on the a11y tree
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: BadgeMedal(badge: BadgeCatalog.distance[2], unlocked: false),
        ),
      ),
    );

    expect(find.bySemanticsLabel('Thousand Club, locked'), findsOneWidget);
    semantics.dispose();
  });
}
