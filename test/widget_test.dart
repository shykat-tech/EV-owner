import 'package:flutter_test/flutter_test.dart';

import 'package:ev_club/main.dart';

void main() {
  testWidgets('App starts on the Home tab', (WidgetTester tester) async {
    await tester.pumpWidget(const EvClubApp());

    expect(
      find.text('Greeting, your car, membership card, reminders'),
      findsOneWidget,
    );
  });

  testWidgets('Tapping a tab shows that screen', (WidgetTester tester) async {
    await tester.pumpWidget(const EvClubApp());

    // Tap the "Garage" label in the bottom navigation bar.
    await tester.tap(find.text('Garage').last);
    await tester.pumpAndSettle(); // wait for the tab animation to finish

    expect(
      find.text('Documents, charging log, charging map, trips'),
      findsOneWidget,
    );
    // The Home body is hidden now (IndexedStack keeps it, but offstage).
    expect(
      find.text('Greeting, your car, membership card, reminders'),
      findsNothing,
    );
  });

  testWidgets('SOS button shows a message', (WidgetTester tester) async {
    await tester.pumpWidget(const EvClubApp());

    await tester.tap(find.text('SOS'));
    await tester.pump(); // one frame so the SnackBar starts showing

    expect(find.text('SOS pressed (coming in Phase 7)'), findsOneWidget);
  });
}
