import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:ev_club/widgets/pill_nav_bar.dart';

import 'package:ev_club/main.dart';
import 'package:ev_club/router.dart';

void main() {
  // Each test gets a fresh router, so it always starts on Home.
  Future<void> startApp(WidgetTester tester) async {
    await tester.pumpWidget(EvClubApp(router: createRouter()));
    await tester.pumpAndSettle();
  }

  const homeText = 'Welcome back,';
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
    expect(find.byType(PillNavBar), findsOneWidget);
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

  testWidgets('Home fits a small phone screen without overflow', (
    tester,
  ) async {
    // A small Android phone: 360 x 740 logical pixels.
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await startApp(tester);

    // A layout overflow would throw an exception here.
    expect(tester.takeException(), isNull);
    expect(find.text('Welcome back,'), findsOneWidget);

    // Scroll down to check the rest of the sheet builds without overflow too.
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Coming up'), findsOneWidget);
  });
}
