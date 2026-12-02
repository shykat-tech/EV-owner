import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:ev_club/theme/app_accent.dart';
import 'package:ev_club/theme/app_colors.dart';
import 'package:ev_club/theme/app_theme.dart';
import 'package:ev_club/data/badge_catalog.dart';
import 'package:ev_club/models/club_badge.dart';
import 'package:ev_club/theme/app_spacing.dart';
import 'package:ev_club/widgets/app_backdrop.dart';
import 'package:ev_club/widgets/glass_nav_icon.dart';
import 'package:ev_club/widgets/badge_medal.dart';

void main() {
  test('Grey accent, light blue only for progress, see-through screens', () {
    final theme = AppTheme.dark();

    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.primary, AppColors.accent);
    expect(theme.extension<AppAccent>(), AppAccent.mono);
    // Screens are transparent: the AppBackdrop (glow) shows behind them.
    expect(theme.scaffoldBackgroundColor, Colors.transparent);
    expect(theme.progressIndicatorTheme.color, AppColors.accentBlue);
    expect(theme.sliderTheme.activeTrackColor, AppColors.accentBlue);
  });

  testWidgets('The back circle lines up with the 16 px page padding', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    Scaffold(appBar: AppBar(title: const Text('X'))),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(GlassNavIcon)).dx, AppSpacing.md);
  });

  testWidgets('Every page sits on the backdrop', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(body: Text('Page')),
      ),
    );
    expect(
      find.ancestor(of: find.text('Page'), matching: find.byType(AppBackdrop)),
      findsOneWidget,
    );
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

  test('Every badge has a stage; stages rise within each family', () {
    for (final family in [
      BadgeCatalog.distance,
      BadgeCatalog.years,
      BadgeCatalog.streak,
    ]) {
      for (var i = 1; i < family.length; i++) {
        expect(
          family[i].tier.index,
          greaterThanOrEqualTo(family[i - 1].tier.index),
          reason: family[i].title,
        );
      }
    }
    expect(BadgeTier.gold.emblem, BadgeEmblem.crown);
    expect(BadgeTier.diamond.emblem, BadgeEmblem.diamond);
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

    expect(find.text('1K KM'), findsOneWidget);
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

    expect(
      find.bySemanticsLabel('Thousand Club, Silver, locked'),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
