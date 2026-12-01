import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:ev_club/main.dart';
import 'package:ev_club/router.dart';

void main() {
  // Each test gets a fresh router, so it always starts on Home.
  Future<void> startApp(WidgetTester tester) async {
    await tester.pumpWidget(EvClubApp(router: createRouter()));
    await tester.pumpAndSettle();
  }

  const homeText = 'Greeting, your car, membership card, reminders';
  const garageText = 'Documents, charging log, charging map, trips';
  const documentsText = 'Your car documents and expiry dates';

  testWidgets('App starts on the Home tab', (tester) async {
    await startApp(tester);

    expect(find.text(homeText), findsOneWidget);
  });

  testWidgets('Tapping a tab shows that screen', (tester) async {
    await startApp(tester);

    await tester.tap(find.text('Garage').last);
    await tester.pumpAndSettle();

    expect(find.text(garageText), findsOneWidget);
    expect(find.text(homeText), findsNothing);
  });

  testWidgets('Documents opens on top of Garage, tabs stay visible', (
    tester,
  ) async {
    await startApp(tester);
    await tester.tap(find.text('Garage').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open documents'));
    await tester.pumpAndSettle();

    expect(find.text(documentsText), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    // Back arrow returns to Garage.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text(garageText), findsOneWidget);
  });

  testWidgets('Each tab remembers its own screen', (tester) async {
    await startApp(tester);
    await tester.tap(find.text('Garage').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open documents'));
    await tester.pumpAndSettle();

    // Go to Club, then back to Garage: Documents is still open.
    await tester.tap(find.text('Club').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Garage').last);
    await tester.pumpAndSettle();
    expect(find.text(documentsText), findsOneWidget);

    // Tapping Garage again resets the tab to its first screen.
    await tester.tap(find.text('Garage').last);
    await tester.pumpAndSettle();
    expect(find.text(garageText), findsOneWidget);
  });

  testWidgets('SOS button shows a message', (tester) async {
    await startApp(tester);

    await tester.tap(find.text('SOS'));
    await tester.pump();

    expect(find.text('SOS pressed (coming in Phase 7)'), findsOneWidget);
  });
}
