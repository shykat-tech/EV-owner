import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:ev_club/theme/app_accent.dart';
import 'package:ev_club/theme/app_colors.dart';
import 'package:ev_club/theme/app_theme.dart';
import 'package:ev_club/widgets/member_card.dart';

void main() {
  test('Without a car, the theme uses the default (copper) accent', () {
    final theme = AppTheme.dark();

    expect(theme.brightness, Brightness.dark);
    expect(
      theme.colorScheme.primary,
      AppAccent.fromCarColour(AppColors.defaultAccent).base,
    );
    expect(theme.scaffoldBackgroundColor, AppColors.background);
  });

  test('The accent comes from the car colour', () {
    const blueCar = Color(0xFF4E6A8C);
    final theme = AppTheme.dark(accentSource: blueCar);
    final accent = theme.extension<AppAccent>()!;

    // Same hue as the car (still blue).
    expect(
      HSLColor.fromColor(accent.base).hue,
      closeTo(HSLColor.fromColor(blueCar).hue, 1),
    );
    expect(theme.colorScheme.primary, accent.base);
  });

  test('A black or white car still gives a readable accent', () {
    for (final car in const [Color(0xFF000000), Color(0xFFFFFFFF)]) {
      final lightness = HSLColor.fromColor(AppAccent.fromCarColour(car).base)
          .lightness;
      // 0.45–0.65, with a little room for rounding (colours are 0–255).
      expect(lightness, inInclusiveRange(0.44, 0.66));
    }
  });

  test('Headlines use the serif font, body text uses the sans font', () {
    final textTheme = AppTheme.dark().textTheme;

    expect(textTheme.displaySmall?.fontFamily, AppTheme.serif);
    expect(textTheme.bodyMedium?.fontFamily, AppTheme.sans);
    expect(textTheme.bodyMedium?.fontFamilyFallback, AppTheme.banglaFallback);
  });

  testWidgets('MemberCard shows the member details', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: MemberCard(
            memberName: 'Test Member',
            memberNumber: 'EVC 0000 0001',
            carName: 'MG 4',
            memberSince: '2026',
          ),
        ),
      ),
    );

    expect(find.text('Test Member'), findsOneWidget);
    expect(find.text('EVC 0000 0001'), findsOneWidget);
    expect(find.text('MG 4'), findsOneWidget);
    expect(find.text('Since 2026'), findsOneWidget);
  });
}
