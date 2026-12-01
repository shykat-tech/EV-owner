import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:ev_club/theme/app_accent.dart';
import 'package:ev_club/theme/app_colors.dart';
import 'package:ev_club/theme/app_theme.dart';
import 'package:ev_club/widgets/member_card.dart';

void main() {
  test('One accent for everyone: Champagne', () {
    final theme = AppTheme.dark();

    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.primary, AppColors.champagne);
    expect(theme.extension<AppAccent>(), AppAccent.champagne);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
  });

  test('SOS red is never the accent', () {
    final theme = AppTheme.dark();
    expect(theme.colorScheme.error, AppColors.sos);
    expect(theme.colorScheme.primary, isNot(AppColors.sos));
  });

  test('One typeface (Inter), tight tracking on big titles', () {
    final textTheme = AppTheme.dark().textTheme;

    expect(textTheme.displaySmall?.fontFamily, AppTheme.sans);
    expect(textTheme.bodyMedium?.fontFamily, AppTheme.sans);
    expect(textTheme.bodyMedium?.fontFamilyFallback, AppTheme.banglaFallback);
    // Large titles are set tight, like Apple's.
    expect(textTheme.displaySmall!.letterSpacing, lessThan(0));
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
