import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ev_club/data/club_data.dart';
import 'package:ev_club/data/member_accounts.dart';
import 'package:ev_club/main.dart';
import 'package:ev_club/models/car.dart';
import 'package:ev_club/models/concierge_request.dart';
import 'package:ev_club/models/appearance.dart';
import 'package:ev_club/models/owner.dart';
import 'package:ev_club/theme/app_colors.dart';
import 'package:ev_club/theme/app_palette.dart';
import 'package:ev_club/utils/haptics.dart';
import 'package:ev_club/models/trip.dart';
import 'package:ev_club/data/demo_trips.dart';
import 'package:ev_club/providers/concierge_provider.dart';
import 'package:ev_club/providers/location_provider.dart';
import 'package:ev_club/providers/storage_provider.dart';
import 'package:ev_club/screens/home/hero_car_card.dart';
import 'package:ev_club/screens/sos/sos_screen.dart';
import 'package:ev_club/services/notification_service.dart';
import 'package:ev_club/services/route_service.dart';
import 'package:ev_club/utils/date_format.dart';
import 'package:ev_club/widgets/route_sketch.dart';
import 'package:ev_club/widgets/route_thumbnail.dart';
import 'package:ev_club/widgets/pill_nav_bar.dart';
import 'package:ev_club/widgets/sos_button.dart';

import 'fakes.dart';

/// The fakes of the current test (set by startApp).
late FakeNotificationService notifications;
late FakeLocationService location;
late FakeRouteService routes;

/// An owner who already finished onboarding.
final testOwner = Owner(
  name: 'Rahim Ahmed',
  phone: '+8801712345678',
  memberNumber: 'EVC 0001 2846',
  joinedAt: DateTime(2026, 1, 15),
  car: const Car(
    brand: 'BYD',
    model: 'Seal',
    bodyType: 'Electric sedan',
    colourName: 'Arctic Blue',
    colour: Color(0xFF4E6A8C),
    imagePath: 'assets/cars/byd_seal.webp',
  ),
);

/// Rahim's admin-made account: 860 km, car from March 2025 (100 km,
/// 500 km and 1-year badges earned).
final rahim = MemberAccounts.byPhone('+8801712345678')!;

/// Starts the app on a small phone screen (360 x 740).
/// With [owner], the app starts as if that owner had already signed up.
/// [activeDaysAgo]: days (counted back from today) with a logged drive,
/// to give the streak a history.
Future<SharedPreferences> startApp(
  WidgetTester tester, {
  Owner? owner,
  Iterable<int> activeDaysAgo = const [],
  List<Trip> trips = const [],
}) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // Like the phone's "Remove animations" setting: endless background
  // animations (the onboarding night-drive scene) stand still, so
  // pumpAndSettle can finish.
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

  // Fake phone storage for tests.
  SharedPreferences.setMockInitialValues({
    if (owner != null) 'owner': jsonEncode(owner.toJson()),
    if (trips.isNotEmpty)
      'trips': jsonEncode([for (final trip in trips) trip.toJson()]),
    'check_in_days': [
      for (final days in activeDaysAgo)
        dateOnly(DateTime.now().subtract(Duration(days: days)))
            .toIso8601String()
            .substring(0, 10),
    ],
  });
  final prefs = await SharedPreferences.getInstance();
  notifications = FakeNotificationService();
  location = FakeLocationService();
  routes = FakeRouteService();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        notificationServiceProvider.overrideWithValue(notifications),
        locationServiceProvider.overrideWithValue(location),
        routeServiceProvider.overrideWithValue(routes),
      ],
      child: const EvClubApp(),
    ),
  );
  await tester.pumpAndSettle(); // let the splash animation finish
  return prefs;
}

/// Opens Profile (where SOS lives now) and scrolls to the SOS button.
Future<void> openSos(WidgetTester tester) async {
  await tapOn(tester, find.byTooltip('Profile'));
  await tester.scrollUntilVisible(
    find.byType(SosButton),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

/// Presses and holds the SOS button (on Profile) until it fires.
Future<void> holdSos(WidgetTester tester) async {
  await openSos(tester);
  final gesture = await tester.startGesture(
    tester.getCenter(find.byType(SosButton)),
  );
  // In a scrolling page, a press only counts as a press after ~0.1 s (until
  // then it could still become a scroll). Then the first frame starts the
  // animation's clock, and we jump 3 s ahead.
  await tester.pump(const Duration(milliseconds: 150));
  await tester.pump();
  await tester.pump(SosButton.holdDuration);
  await tester.pump(const Duration(milliseconds: 100));
  await gesture.up();
  await tester.pumpAndSettle();
}

/// Taps a widget, scrolling to it first if it's off screen.
Future<void> tapOn(WidgetTester tester, Finder finder) async {
  // Lists only build what's on screen: scroll until it exists.
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('First launch', () {
    testWidgets('Splash leads to the Welcome screen', (tester) async {
      await startApp(tester);

      expect(find.text('A private club for EV owners'), findsOneWidget);
      expect(find.byType(PillNavBar), findsNothing); // no tabs in onboarding
    });

    testWidgets('Phone step checks the format and unknown numbers', (
      tester,
    ) async {
      await startApp(tester);
      await tapOn(tester, find.text('Sign in'));

      await tapOn(tester, find.text('Send code'));
      expect(
        find.text('Enter a 10-digit number, e.g. 1712345678'),
        findsOneWidget,
      );

      // Right format, but our team never created this account.
      await tester.enterText(find.byType(TextFormField), '1555555555');
      await tapOn(tester, find.text('Send code'));
      expect(find.textContaining("isn't registered"), findsOneWidget);
      expect(find.text('Enter the code'), findsNothing);
    });

    testWidgets('Signing in loads the account the admin created', (
      tester,
    ) async {
      final prefs = await startApp(tester);

      // Welcome → phone (Nadia's account exists in MemberAccounts).
      await tapOn(tester, find.text('Sign in'));
      await tester.enterText(find.byType(TextFormField), '1812345678');
      await tapOn(tester, find.text('Send code'));

      // Code: typing 6 digits continues automatically.
      expect(find.text('Enter the code'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '123456');

      // The arrival scene: halfway through, the greeting is showing.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1500));
      expect(find.text('Welcome,'), findsOneWidget);
      expect(find.text('Nadia.'), findsOneWidget);

      // It ends by itself and opens Home: no button to press.
      await tester.pumpAndSettle();
      expect(find.text('Nadia'), findsOneWidget); // header, beside the avatar
      expect(find.byType(PillNavBar), findsOneWidget);

      // Saved on the phone, with the car our team set up.
      final saved = Owner.fromJson(
        jsonDecode(prefs.getString('owner')!) as Map<String, Object?>,
      );
      expect(saved.name, 'Nadia Islam');
      expect(saved.phone, '+8801812345678');
      expect(saved.car.displayName, 'BYD Seal');
      expect(saved.car.plate.toString(), 'Dhaka Metro-GA 21-4410');

      // Notification permission is asked once, at the end of sign-in.
      expect(notifications.permissionRequests, 1);
    });
  });

  group('Returning owner', () {
    testWidgets('Splash goes straight to Home', (tester) async {
      await startApp(tester, owner: testOwner);

      expect(find.text('Rahim'), findsOneWidget);
      expect(find.text(greetingFor(DateTime.now())), findsOneWidget);
      expect(find.text('BYD Seal'), findsOneWidget); // the hero card
    });

    testWidgets('Home fits a small phone without overflow', (tester) async {
      await startApp(tester, owner: testOwner);
      expect(tester.takeException(), isNull);

      // Scroll down: the rest of the sheet must fit too.
      await tester.drag(find.byType(ListView).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Coming up'), findsOneWidget);
    });

    testWidgets('Three tabs: Home, Garage, Rewards (no Profile tab)', (
      tester,
    ) async {
      await startApp(tester, owner: rahim);
      final bar = find.byType(PillNavBar);
      for (final tab in ['Home', 'Garage', 'Rewards']) {
        expect(
          find.descendant(of: bar, matching: find.byTooltip(tab)),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(of: bar, matching: find.byTooltip('Profile')),
        findsNothing,
      );

      await tapOn(tester, find.byTooltip('Rewards'));
      expect(find.text('NEXT UP'), findsOneWidget);
    });

    testWidgets('The avatar opens Profile over the tabs; Back returns', (
      tester,
    ) async {
      await startApp(tester, owner: testOwner);
      await tapOn(tester, find.byTooltip('Profile')); // avatar + greeting

      expect(find.text('Rahim Ahmed'), findsOneWidget);
      expect(find.byType(PillNavBar), findsNothing); // full screen

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('BYD Seal'), findsOneWidget); // the hero card
      expect(find.byType(PillNavBar), findsOneWidget);
    });

    testWidgets('Streak: Rewards card → Log today → one more day', (
      tester,
    ) async {
      // Rahim's demo history: 12 days, one rest day, today not logged.
      await startApp(
        tester,
        owner: rahim,
        activeDaysAgo: [
          for (var d = 1; d <= 13; d++)
            if (d != 6) d,
        ],
      );
      // A streak of 2+ days → the 8 PM reminder is scheduled.
      expect(notifications.streakReminders.last, 12);

      await tapOn(tester, find.byTooltip('Rewards'));
      expect(find.text('12'), findsOneWidget);
      expect(find.text('Best 12'), findsOneWidget);

      await tapOn(tester, find.text('Log today'));
      expect(find.text('Log today’s drive'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '900');
      await tapOn(tester, find.text('Save reading'));

      expect(find.text('13'), findsOneWidget);
      expect(find.text('Log today'), findsNothing);
      // Today is logged: the reminder moves to tomorrow, still on.
      expect(notifications.streakReminders.last, 13);
    });

    testWidgets('Streak: the Home capsule opens the Streak screen', (
      tester,
    ) async {
      await startApp(tester, owner: rahim, activeDaysAgo: [1, 2, 3]);
      expect(find.bySemanticsLabel(RegExp('3-day streak')), findsOneWidget);

      await tapOn(tester, find.byTooltip('Streak'));
      expect(find.text('How it works'), findsOneWidget);
      expect(find.text('Log today to keep it going.'), findsOneWidget);
    });

    testWidgets('Streak: the 7th day unlocks the Full Week badge', (
      tester,
    ) async {
      await startApp(tester, owner: rahim, activeDaysAgo: [1, 2, 3, 4, 5, 6]);
      await tapOn(tester, find.byTooltip('Streak'));
      await tapOn(tester, find.text('Log today'));
      await tester.enterText(find.byType(TextFormField), '900');
      await tapOn(tester, find.text('Save reading'));

      expect(find.text('NEW BADGE'), findsOneWidget);
      expect(find.text('Full Week'), findsOneWidget);
    });

    testWidgets('Plan opens the trip planner over the tabs', (tester) async {
      await startApp(tester, owner: rahim);
      await tapOn(tester, find.byTooltip('Plan a trip'));

      expect(find.text('Plan a trip'), findsOneWidget); // the title
      expect(find.byType(PillNavBar), findsNothing); // full screen
      expect(find.text('Current location'), findsOneWidget); // fake GPS
      expect(find.text('80%'), findsOneWidget); // battery slider

      // No destination yet: Plan route is off.
      final planRoute = find.widgetWithText(FilledButton, 'Plan route');
      expect(tester.widget<FilledButton>(planRoute).onPressed, isNull);

      // Typing filters the list.
      await tester.enterText(find.byType(TextField), 'cox');
      await tester.pumpAndSettle();
      expect(find.text('Sylhet'), findsNothing);

      // Picking it switches Plan route on.
      await tester.tap(find.text('Cox’s Bazar').last);
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(planRoute).onPressed, isNotNull);
    });

    testWidgets('Plan route: map, charging stop and Start this trip', (
      tester,
    ) async {
      await startApp(tester, owner: rahim); // BYD Seal: ~460 km range
      await tapOn(tester, find.byTooltip('Plan a trip'));
      await tester.tap(find.text('Cox’s Bazar'));
      await tester.pumpAndSettle();
      await tapOn(tester, find.text('Plan route'));

      expect(routes.requests, 1);
      expect(find.text('To Cox’s Bazar'), findsOneWidget);
      // ~335 km from 80%: one fast charge on the way, nothing portable.
      expect(find.text('CHARGE'), findsOneWidget);
      expect(find.textContaining('→ charge to 80%'), findsOneWidget);
      expect(find.text('No charger in reach'), findsNothing);

      await tapOn(tester, find.text('Start this trip'));
      expect(find.text('Live trip'), findsOneWidget);
    });

    testWidgets('Plan from abroad (emulator GPS) starts from Dhaka', (
      tester,
    ) async {
      await startApp(tester, owner: rahim);
      location.here = const LatLng(37.42, -122.08); // Mountain View, CA
      await tapOn(tester, find.byTooltip('Plan a trip'));
      expect(find.text('Dhaka (you’re outside Bangladesh)'), findsOneWidget);

      await tester.tap(find.text('Cox’s Bazar'));
      await tester.pumpAndSettle();
      await tapOn(tester, find.text('Plan route'));
      expect(find.textContaining('outside Bangladesh'), findsOneWidget);
      expect(find.textContaining('with -'), findsNothing); // no negative %
    });

    testWidgets('The Plan button shows its label when there is room', (
      tester,
    ) async {
      await startApp(tester, owner: testOwner);
      // 360 px (the test phone, with its wide test font): icon only.
      expect(find.text('Plan'), findsNothing);

      tester.view.physicalSize = const Size(430, 932); // a big phone
      await tester.pumpAndSettle();
      expect(find.text('Plan'), findsOneWidget);
    });

    testWidgets('Trips: circuit cards open one at a time', (tester) async {
      final trips = DemoTrips.forAccount(rahim.phone, DateTime.now());
      await startApp(tester, owner: rahim, trips: trips);
      await tapOn(tester, find.byTooltip('Garage'));
      await tapOn(tester, find.text('Trips'));

      expect(find.text('KM DRIVEN'), findsOneWidget);
      expect(find.text('${trips.length}'), findsOneWidget); // TRIPS
      // Closed cards: quiet sketches, no map tiles.
      expect(find.byType(RouteSketch), findsWidgets);
      expect(find.byType(RouteThumbnail), findsNothing);
      expect(find.text('SPEED'), findsNothing); // all closed

      // Open the newest trip (the evening drive): telemetry appears.
      await tapOn(tester, find.text('Evening drive'));
      expect(find.text('SPEED'), findsOneWidget);
      expect(find.text('Full map'), findsOneWidget);
      expect(find.byType(RouteThumbnail), findsOneWidget); // the real map
      expect(find.text('S1'), findsNothing); // no F1 sectors any more

      // Tapping it again closes it.
      await tapOn(tester, find.text('Evening drive'));
      expect(find.text('SPEED'), findsNothing);
    });

    testWidgets('Trips: a trip that never moved shows a placeholder', (
      tester,
    ) async {
      final start = DateTime.now().subtract(const Duration(hours: 3));
      final still = Trip(
        id: 'still',
        startedAt: start,
        endedAt: start.add(const Duration(seconds: 20)),
        distanceKm: 0,
        route: const [LatLng(23.79, 90.40), LatLng(23.79, 90.40)],
        times: [start, start.add(const Duration(seconds: 20))],
      );
      await startApp(tester, owner: testOwner, trips: [still]);
      await tapOn(tester, find.byTooltip('Garage'));
      await tapOn(tester, find.text('Trips'));

      expect(find.text('No route recorded'), findsOneWidget);
      // Opening it doesn't crash either.
      await tapOn(tester, find.text(still.title));
      expect(find.text('Full map'), findsOneWidget);
    });

    testWidgets('Trips: Add sample trips fills the list with circuits', (
      tester,
    ) async {
      await startApp(tester, owner: testOwner);
      await tapOn(tester, find.byTooltip('Garage'));
      await tapOn(tester, find.text('Trips'));

      await tapOn(tester, find.text('Add sample trips'));
      // ~415 km of samples: the first distance badges unlock on top.
      expect(find.text('NEW BADGE'), findsOneWidget);
      await tapOn(tester, find.text('Done'));

      expect(find.text('Evening drive'), findsOneWidget); // the newest
      expect(find.byType(RouteSketch), findsWidgets);
      expect(find.text('No route recorded'), findsNothing);
      // Something to draw now: the offer is gone.
      expect(find.text('Add sample trips'), findsNothing);
    });

    testWidgets('Trips: an old trip without times explains why', (
      tester,
    ) async {
      final old = Trip(
        id: 'old',
        startedAt: DateTime.now().subtract(const Duration(days: 1, hours: 2)),
        endedAt: DateTime.now().subtract(const Duration(days: 1, hours: 1)),
        distanceKm: 12,
        route: const [LatLng(23.78, 90.40), LatLng(23.80, 90.41)],
      );
      await startApp(tester, owner: testOwner, trips: [old]);
      await tapOn(tester, find.byTooltip('Garage'));
      await tapOn(tester, find.text('Trips'));
      await tapOn(tester, find.text(old.title));

      expect(find.textContaining('recorded for trips from now on'), findsOne);
      await tapOn(tester, find.byTooltip('Delete trip'));
      expect(find.text('Trip deleted'), findsOneWidget);
    });

    testWidgets('Home: Start a trip above the gauges opens the live trip', (
      tester,
    ) async {
      await startApp(tester, owner: testOwner);
      final start = find.text('Start a trip');
      expect(
        tester.getTopLeft(start).dy,
        lessThan(tester.getTopLeft(find.text('Driven')).dy),
      );
      await tapOn(tester, start);
      expect(find.text('Live trip'), findsOneWidget);
    });

    testWidgets('Home: hero card, gauges in order, events, concierge last', (
      tester,
    ) async {
      await startApp(tester, owner: rahim);

      // The hero card: chip, name, plate placeholder, highlights.
      expect(find.byType(HeroCarCard), findsOneWidget);
      expect(find.text('ADD YOUR DOCUMENTS'), findsOneWidget); // none yet
      expect(find.text('ODOMETER'), findsOneWidget);
      expect(find.text('860 km'), findsWidgets); // hero + Driven gauge

      // Gauge cards, left to right: Driven, This month, Charging price…
      final driven = tester.getTopLeft(find.text('Driven'));
      final month = tester.getTopLeft(find.text('This month'));
      final price = tester.getTopLeft(find.text('Charging price'));
      expect(driven.dx, lessThan(month.dx));
      expect(month.dx, lessThan(price.dx));

      // Rewards comes before the Concierge, which is last.
      await tester.scrollUntilVisible(
        find.text('Need anything?'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      final rewards = tester.getTopLeft(find.text('Rewards').first);
      final concierge = tester.getTopLeft(find.text('Concierge'));
      expect(rewards.dy, lessThan(concierge.dy));
    });

    testWidgets('Swiping along the tab bar switches tabs', (tester) async {
      await startApp(tester, owner: rahim);
      // Start on the Home circle, slide right past Garage to Rewards.
      final home = tester.getCenter(find.byTooltip('Home'));
      final rewards = tester.getCenter(find.byTooltip('Rewards'));
      await tester.dragFrom(home, Offset(rewards.dx - home.dx, 0));
      await tester.pumpAndSettle();
      expect(find.text('NEXT UP'), findsOneWidget); // the Rewards tab

      // And back to Home with a swipe the other way.
      await tester.dragFrom(rewards, Offset(home.dx - rewards.dx, 0));
      await tester.pumpAndSettle();
      expect(find.byType(HeroCarCard), findsOneWidget);
    });

    testWidgets('Rewards: odometer on the spot, ready rewards first', (
      tester,
    ) async {
      await startApp(tester, owner: rahim); // has the 1-year reward
      await tapOn(tester, find.byTooltip('Rewards'));

      // The ready reward (Café Mango, First Year) is above locked ones.
      final ready = find.text('Dinner for two, on us');
      final locked = find.text('A free full wash'); // Thousand Club
      await tester.dragUntilVisible(
        ready,
        find.byType(ListView).first, // the page's list
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      expect(find.text('READY'), findsWidgets);
      expect(
        tester.getTopLeft(ready).dy,
        lessThan(tester.getTopLeft(locked).dy),
      );

      // Update odometer opens the sheet right here; saving stays here.
      // (It's above the rewards: scroll back up to it.)
      await tester.dragUntilVisible(
        find.text('Update odometer'),
        find.byType(ListView).first,
        const Offset(0, 200),
      );
      await tapOn(tester, find.text('Update odometer'));
      expect(find.text('Save reading'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '900');
      await tapOn(tester, find.text('Save reading'));
      expect(find.text('My Vehicle'), findsNothing); // never left Rewards
      expect(find.textContaining('Now 900 km'), findsOneWidget);
    });

    testWidgets('Appearance: accent, tone, motion and haptics', (tester) async {
      final prefs = await startApp(tester, owner: testOwner);
      await tapOn(tester, find.byTooltip('Profile'));
      await tapOn(tester, find.text('Appearance'));

      // Mint: the theme's live colour (progress, sliders) follows.
      await tapOn(tester, find.text('Mint'));
      ThemeData theme() => Theme.of(tester.element(find.text('Appearance')));
      expect(theme().progressIndicatorTheme.color, AccentChoice.mint.color);
      expect(AppColors.live, AccentChoice.mint.color);

      // Graphite tone: the backdrop's colours follow.
      await tapOn(tester, find.text('Graphite'));
      expect(AppColors.backgroundTop, ToneChoice.graphite.top);

      // Haptics off; Reduce motion on (the whole app sees "no animations").
      await tapOn(tester, find.text('Haptics'));
      expect(Haptics.enabled, isFalse);
      await tapOn(tester, find.text('Reduce motion'));
      expect(
        MediaQuery.disableAnimationsOf(tester.element(find.text('Appearance'))),
        isTrue,
      );

      // Saved on the phone.
      final saved = Appearance.fromJson(
        jsonDecode(prefs.getString('appearance')!) as Map<String, Object?>,
      );
      expect(saved.accent, AccentChoice.mint);
      expect(saved.tone, ToneChoice.graphite);
      expect(saved.haptics, isFalse);

      // Back to default.
      await tapOn(tester, find.text('Back to default'));
      expect(AppColors.live, AccentChoice.ice.color);
      expect(Haptics.enabled, isTrue);
    });

    testWidgets('Tapping a tab shows that screen', (tester) async {
      await startApp(tester, owner: testOwner);

      await tapOn(tester, find.byTooltip('Garage'));

      expect(find.text('Charging log'), findsOneWidget);
      expect(find.byType(HeroCarCard), findsNothing); // Home is hidden
    });

    testWidgets('Documents opens on top of Garage, tabs stay visible', (
      tester,
    ) async {
      await startApp(tester, owner: testOwner);
      await tapOn(tester, find.byTooltip('Garage'));
      await tapOn(tester, find.text('Documents'));

      expect(find.text('No documents yet'), findsOneWidget);
      expect(find.byType(PillNavBar), findsOneWidget);

      await tapOn(tester, find.byType(BackButton));
      expect(find.text('Charging log'), findsOneWidget); // Garage hub
    });

    testWidgets('Add a document: type + expiry date, then it is listed', (
      tester,
    ) async {
      final prefs = await startApp(tester, owner: testOwner);
      await tapOn(tester, find.byTooltip('Garage'));
      await tapOn(tester, find.text('Documents'));
      await tapOn(tester, find.text('Add document'));

      // Save stays disabled until a type and a date are chosen.
      final saveButton = find.widgetWithText(FilledButton, 'Save document');
      expect(tester.widget<FilledButton>(saveButton).onPressed, isNull);

      await tapOn(tester, find.text('Insurance'));
      await tapOn(tester, find.text('Choose a date'));
      await tapOn(tester, find.text('OK')); // accept the suggested date
      await tapOn(tester, saveButton);

      // Back on the list, with the new document; saved on the phone.
      expect(find.text('Insurance'), findsOneWidget);
      expect(find.text('No documents yet'), findsNothing);
      expect(prefs.getString('documents'), contains('insurance'));

      // Its expiry reminders were scheduled.
      expect(notifications.scheduled.single.type.label, 'Insurance');
    });

    testWidgets('Log a charging session; totals update', (tester) async {
      await startApp(tester, owner: testOwner);
      await tapOn(tester, find.byTooltip('Garage'));
      await tapOn(tester, find.text('Charging log'));
      expect(find.text('Nothing logged yet'), findsOneWidget);

      // Log a charge → the quick sheet → Station opens the full form.
      await tapOn(tester, find.text('Log a charge'));
      await tapOn(tester, find.text('Station'));
      await tapOn(tester, find.text('Gulshan 2')); // quick-pick a station
      await tester.enterText(find.byType(TextFormField).at(1), '30');
      await tester.enterText(find.byType(TextFormField).at(2), '450');
      await tester.pump();
      expect(find.text('৳15 per kWh'), findsOneWidget); // live hint
      await tapOn(tester, find.text('Save session'));

      // Back on the log: the session and this month's totals.
      expect(find.text('Gulshan Avenue Fast Charge'), findsOneWidget);
      expect(find.text('৳450'), findsWidgets); // big headline + row
      expect(find.textContaining('30.0 kWh'), findsWidgets);
    });

    testWidgets('Quick log: a home charge in two taps, pre-filled', (
      tester,
    ) async {
      await startApp(tester, owner: testOwner);
      await tapOn(tester, find.byTooltip('Garage'));
      await tapOn(tester, find.text('Charging log'));

      await tapOn(tester, find.text('Log a charge'));
      await tapOn(tester, find.text('Home'));
      // Pre-filled (nothing driven yet → 20 kWh), cost from ৳10/kWh.
      expect(find.textContaining('~৳200'), findsOneWidget);
      await tapOn(tester, find.text('Save'));

      expect(find.text('Home charge'), findsOneWidget);
      expect(find.text('৳200'), findsWidgets);
    });

    testWidgets('Home: "Plugged in at home?" logs a charge in one tap', (
      tester,
    ) async {
      // Sample drives after the odometer reading: km to account for.
      await startApp(
        tester,
        owner: rahim,
        trips: DemoTrips.samples(DateTime.now()),
      );
      await tapOn(tester, find.text('Yes, log it'));
      expect(find.text('Plugged in at home?'), findsNothing);

      await tapOn(tester, find.byTooltip('Garage'));
      await tapOn(tester, find.text('Charging log'));
      expect(find.text('Home charge'), findsOneWidget);
    });

    testWidgets('Charging map: filters by area', (tester) async {
      await startApp(tester, owner: testOwner);
      await tapOn(tester, find.byTooltip('Garage'));
      await tapOn(tester, find.text('Charging map'));

      await tapOn(tester, find.text('Cox’s Bazar'));
      expect(find.text('Kolatoli Beach Charge'), findsOneWidget);
      expect(find.text('Gulshan Avenue Fast Charge'), findsNothing);
      expect(find.text('3 stations'), findsOneWidget);
    });

    testWidgets('Home: the Rewards card opens Rewards', (tester) async {
      await startApp(tester, owner: rahim); // 860 km: 140 km to 1K
      await tapOn(tester, find.text('Next: Thousand Club'));
      expect(find.text('Rewards'), findsOneWidget);
      expect(find.text('NEXT UP'), findsOneWidget);
      expect(find.text('140 km to go'), findsWidgets);
    });

    testWidgets('Rewards: an earned badge → its reward QR', (tester) async {
      await startApp(tester, owner: rahim); // has the 1-year badge
      await tapOn(tester, find.text('Next: Thousand Club'));

      await tapOn(tester, find.text('First Year'));
      expect(find.text('Earned 12 Mar 2026'), findsOneWidget);
      expect(find.text('YOUR REWARD'), findsOneWidget);

      await tapOn(tester, find.text('Use reward'));
      expect(find.byType(QrImageView), findsOneWidget);
      expect(
        find.text('Show this at Café Mango: Dinner for two, on us.'),
        findsOneWidget,
      );
    });

    testWidgets('A new odometer reading unlocks and celebrates a badge', (
      tester,
    ) async {
      final prefs = await startApp(tester, owner: rahim);
      // Badges Rahim already had at sign-in are not celebrated.
      expect(find.text('NEW BADGE'), findsNothing);

      await tapOn(tester, find.byTooltip('Profile'));
      await tapOn(tester, find.text('My Vehicle'));
      await tapOn(tester, find.text('Odometer'));

      // Odometers only go up.
      await tester.enterText(find.byType(TextFormField), '500');
      await tapOn(tester, find.text('Save reading'));
      expect(find.textContaining('lower than your last reading'), findsOne);

      await tester.enterText(find.byType(TextFormField), '1200');
      await tapOn(tester, find.text('Save reading'));

      // The celebration opens by itself, over everything.
      expect(find.text('NEW BADGE'), findsOneWidget);
      expect(find.text('Thousand Club'), findsOneWidget);
      expect(prefs.getStringList('seen_badges'), contains('km-1000'));

      await tapOn(tester, find.text('Done'));
      expect(find.text('NEW BADGE'), findsNothing);
      expect(find.text('1,200 km'), findsOneWidget); // the Odometer row
    });

    testWidgets('Charging map lists the Dhaka stations', (tester) async {
      await startApp(tester, owner: testOwner);
      await tapOn(tester, find.byTooltip('Garage'));
      await tapOn(tester, find.text('Charging map'));

      // The fake GPS puts us in Gulshan: distances are shown.
      expect(find.textContaining('turn on location'), findsNothing);
      expect(find.textContaining(' km'), findsWidgets);
    });

    testWidgets('Charging map without location shows a hint', (tester) async {
      await startApp(tester, owner: testOwner);
      location.permissionGranted = false;
      await tapOn(tester, find.byTooltip('Garage'));
      await tapOn(tester, find.text('Charging map'));

      expect(find.textContaining('turn on location'), findsOneWidget);
      expect(find.text('Gulshan Avenue Fast Charge'), findsOneWidget);
    });

    testWidgets('Club: RSVP to an event, then see the ticket', (tester) async {
      final prefs = await startApp(tester, owner: testOwner);
      final event = ClubData.upcomingEvents().first;
      await tapOn(tester, find.text('See all').first); // Home → Club

      await tapOn(tester, find.text(event.title));
      await tapOn(tester, find.text("I'm going"));

      expect(find.text('View ticket'), findsOneWidget);
      expect(prefs.getStringList('rsvps'), [event.id]);

      await tapOn(tester, find.text('View ticket'));
      expect(find.text('Your ticket'), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('Add to calendar'), findsOneWidget);
    });

    testWidgets('Club: privilege → Show my pass', (tester) async {
      await startApp(tester, owner: testOwner);
      final privilege = ClubData.privileges.first;
      await tapOn(tester, find.text('See all').first); // Home → Club

      await tapOn(tester, find.text(privilege.partnerName));
      await tapOn(tester, find.text('Show my pass'));

      expect(find.byType(QrImageView), findsOneWidget);
      expect(
        find.text('Show this at ${privilege.partnerName}: ${privilege.offer}.'),
        findsOneWidget,
      );
    });

    testWidgets('Concierge: quick request → chat → reply → Done', (
      tester,
    ) async {
      final prefs = await startApp(tester, owner: testOwner);
      await tapOn(tester, find.text('Need anything?')); // Home → Concierge
      expect(find.text('How can we help, Rahim?'), findsOneWidget);

      await tapOn(tester, find.text('Charging help'));

      // Full-screen chat: the tabs are hidden, our message is there,
      // and the concierge is "typing".
      expect(find.byType(PillNavBar), findsNothing);
      expect(find.text(RequestType.charging.firstMessage), findsOneWidget);
      expect(find.text('Ayesha is typing…'), findsOneWidget);

      // Fast-forward the fake clock: the scripted reply arrives.
      await tester.pump(ConciergeNotifier.replyDelay);
      expect(find.textContaining('Hi Rahim'), findsOneWidget);
      expect(find.text('Ayesha is typing…'), findsNothing);

      // Write our own message.
      await tester.enterText(find.byType(TextField), 'Thank you!');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      expect(find.text('Thank you!'), findsOneWidget);

      // Later: the job is done.
      await tester.pump(ConciergeNotifier.doneDelay);
      expect(find.text(RequestType.charging.doneReply!), findsOneWidget);
      expect(prefs.getString('concierge_requests'), contains('"done"'));

      // Back on the tab, the request shows its status.
      await tapOn(tester, find.byTooltip('Back'));
      expect(find.byType(PillNavBar), findsOneWidget);
      // "Recent" is below the suggestions: scroll down to it.
      await tester.scrollUntilVisible(
        find.text('Done'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Done'), findsOneWidget);
    });

    testWidgets('Trips: start, drive ~1.1 km, end, see the summary', (
      tester,
    ) async {
      await startApp(tester, owner: testOwner);
      await tapOn(tester, find.byTooltip('Garage'));
      await tapOn(tester, find.text('Trips'));
      await tapOn(tester, find.text('Start a trip'));

      expect(find.text('Live trip'), findsOneWidget);
      expect(find.text('● WAITING FOR GPS…'), findsOneWidget);

      // Two GPS points 0.01° of latitude apart ≈ 1.1 km.
      location.moveTo(const LatLng(23.7800, 90.4000));
      await tester.pump();
      location.moveTo(const LatLng(23.7900, 90.4000));
      await tester.pump();
      expect(find.text('1.1'), findsOneWidget); // big serif "1.1" + "KM"

      await tapOn(tester, find.byTooltip('End trip'));

      expect(find.text('Trip summary'), findsOneWidget);
      expect(find.text('1.1 km'), findsOneWidget);

      // Home's "Driven" and "Trips" stats are real now.
      await tapOn(tester, find.byTooltip('Home'));
      // "Driven" is the 4th gauge card: swipe the sideways row to it.
      await tester.scrollUntilVisible(
        find.text('1.1 km'),
        100,
        scrollable: find.byType(Scrollable).at(1),
      );
      expect(find.text('1.1 km'), findsOneWidget);
    });

    testWidgets('Trips: no location permission → a message, no trip', (
      tester,
    ) async {
      await startApp(tester, owner: testOwner);
      location.permissionGranted = false;
      await tapOn(tester, find.byTooltip('Garage'));
      await tapOn(tester, find.text('Trips'));
      await tapOn(tester, find.text('Start a trip'));

      expect(find.text('Live trip'), findsNothing);
      expect(
        find.text('Turn on location and allow EV Club to record trips.'),
        findsOneWidget,
      );
    });

    testWidgets('SOS: a short tap only shows a hint', (tester) async {
      await startApp(tester, owner: testOwner);

      await openSos(tester);
      await tester.tap(find.byType(SosButton));
      await tester.pumpAndSettle();

      expect(
        find.text('Hold the SOS button for 3 seconds to call for help'),
        findsOneWidget,
      );
      expect(find.text('Sending SOS in'), findsNothing);
    });

    testWidgets('SOS: hold 3 s → countdown → Cancel', (tester) async {
      await startApp(tester, owner: testOwner);

      await holdSos(tester);
      expect(find.text('Sending SOS in'), findsOneWidget);
      expect(find.byType(PillNavBar), findsNothing);

      await tapOn(tester, find.text('Cancel'));
      expect(find.text('Sending SOS in'), findsNothing);
      expect(find.text('Emergency SOS'), findsOneWidget); // back on Profile
    });

    testWidgets('SOS: countdown ends → Help screen → I am safe', (
      tester,
    ) async {
      await startApp(tester, owner: testOwner);
      await holdSos(tester);

      // Let the 5-second countdown run out, one second at a time.
      for (var i = 0; i < SosScreen.countdownSeconds; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pumpAndSettle();

      expect(find.text('Help is on the way'), findsOneWidget);
      expect(find.text('Call 999'), findsOneWidget);
      expect(find.text('23.79250, 90.40780'), findsOneWidget); // fake GPS

      await tapOn(tester, find.text('I am safe'));
      expect(find.text("Glad you're safe. SOS closed."), findsOneWidget);
      expect(find.text('Emergency SOS'), findsOneWidget); // back on Profile
    });

    testWidgets('SOS: Request flatbed tow opens a concierge chat', (
      tester,
    ) async {
      await startApp(tester, owner: testOwner);
      await holdSos(tester);
      for (var i = 0; i < SosScreen.countdownSeconds; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pumpAndSettle();

      await tapOn(tester, find.text('Request flatbed tow'));
      expect(find.text(RequestType.tow.firstMessage), findsOneWidget);

      // Let the scripted replies finish (no timers left at the end).
      await tester.pump(ConciergeNotifier.doneDelay);
    });

    testWidgets('Profile: header card, grouped menus, member pass', (
      tester,
    ) async {
      await startApp(tester, owner: rahim);
      await tapOn(tester, find.byTooltip('Profile'));

      expect(find.text('My Profile'), findsOneWidget);
      expect(find.text('Rahim Ahmed'), findsOneWidget);
      expect(find.text('+880 1712-345678'), findsOneWidget);
      for (final row in ['My Vehicle', 'Language', 'Contact us', 'Sign out']) {
        expect(find.text(row), findsOneWidget);
      }

      // The Member pass row opens the QR.
      await tapOn(tester, find.text('Member pass'));
      expect(find.byType(QrImageView), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Back (the round glass button) returns to Home.
      await tapOn(tester, find.byTooltip('Back'));
      expect(find.text('My Profile'), findsNothing);
    });

    testWidgets('A trip that passes 1,000 km is celebrated', (tester) async {
      // 995 km on the odometer, read before the trip.
      final owner = testOwner.withCar(
        testOwner.car.copyWith(
          odometer: OdometerReading(km: 995, readAt: DateTime(2026, 1, 20)),
        ),
      );
      await startApp(tester, owner: owner);
      await tapOn(tester, find.byTooltip('Garage'));
      await tapOn(tester, find.text('Trips'));
      await tapOn(tester, find.text('Start a trip'));

      // 0.1° of latitude ≈ 11 km: 995 + 11 > 1,000.
      location.moveTo(const LatLng(23.70, 90.40));
      await tester.pump();
      location.moveTo(const LatLng(23.80, 90.40));
      await tester.pump();
      await tapOn(tester, find.byTooltip('End trip'));

      expect(find.text('NEW BADGE'), findsOneWidget);
      expect(find.text('Thousand Club'), findsOneWidget);
      expect(find.textContaining('Shine Auto Detailing'), findsOneWidget);
    });

    testWidgets('Club: tapping a day in the date strip changes the poster', (
      tester,
    ) async {
      await startApp(tester, owner: testOwner);
      final second = ClubData.upcomingEvents()[1];
      await tapOn(tester, find.text('See all').first); // Home → Club
      final day = second.startsAt;
      expect(find.text('${second.goingCount} members going'), findsNothing);

      final chip = find.byKey(ValueKey('day-${day.month}-${day.day}'));
      // The date strip scrolls sideways: it's the 2nd Scrollable on screen.
      await tester.scrollUntilVisible(
        chip,
        100,
        scrollable: find.byType(Scrollable).at(1),
      );
      await tapOn(tester, chip);

      // Only the poster shows "N members going".
      expect(find.text('${second.goingCount} members going'), findsOneWidget);
    });

    testWidgets('Edit profile: change name and number, then save', (
      tester,
    ) async {
      final prefs = await startApp(tester, owner: rahim);
      await tapOn(tester, find.byTooltip('Profile'));

      // The header card opens Edit profile.
      await tapOn(tester, find.text('Rahim Ahmed'));
      expect(find.text('Edit profile'), findsOneWidget);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Rahim Chowdhury');
      await tester.enterText(fields.at(1), '123'); // too short
      await tapOn(tester, find.text('Save'));
      expect(
        find.text('Enter a 10-digit number, e.g. 1712345678'),
        findsOneWidget,
      );

      await tester.enterText(fields.at(1), '1798765432');
      await tapOn(tester, find.text('Save'));

      // Back on Profile with the new details, saved on the phone.
      expect(find.text('Rahim Chowdhury'), findsOneWidget);
      expect(find.text('+880 1798-765432'), findsOneWidget);
      final saved = Owner.fromJson(
        jsonDecode(prefs.getString('owner')!) as Map<String, Object?>,
      );
      expect(saved.name, 'Rahim Chowdhury');
      expect(saved.phone, '+8801798765432');
      expect(saved.photoPath, isNull);
    });

    testWidgets('Add a number plate in My Vehicle', (tester) async {
      final prefs = await startApp(tester, owner: testOwner); // no plate yet
      await tapOn(tester, find.byTooltip('Profile'));

      await tapOn(tester, find.text('Add number plate'));
      expect(find.text('My Vehicle'), findsOneWidget); // the screen's title
      expect(find.text('BYD Seal'), findsOneWidget);

      // Save is disabled until the number is complete.
      final save = find.widgetWithText(FilledButton, 'Save plate');
      await tester.scrollUntilVisible(
        save,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.widget<FilledButton>(save).onPressed, isNull);

      // Pick Chatto Metro + KHA, type 6 digits: the dash is added for you.
      await tapOn(tester, find.text('Chatto Metro'));
      await tapOn(tester, find.text('KHA'));
      await tester.enterText(find.byType(TextField), '114455');
      await tester.pumpAndSettle();
      expect(find.text('11-4455'), findsWidgets); // field + plate preview

      await tapOn(tester, save);

      // Back on Profile, the row shows the plate; it's saved on the phone.
      expect(find.text('Chatto Metro-KHA 11-4455'), findsOneWidget);
      final saved = Owner.fromJson(
        jsonDecode(prefs.getString('owner')!) as Map<String, Object?>,
      );
      expect(saved.car.plate?.toString(), 'Chatto Metro-KHA 11-4455');
    });

    testWidgets('Sign out from Profile', (tester) async {
      final prefs = await startApp(tester, owner: testOwner);
      await tapOn(tester, find.byTooltip('Profile'));

      await tapOn(tester, find.text('Sign out'));

      expect(find.text('A private club for EV owners'), findsOneWidget);
      expect(prefs.getString('owner'), isNull);
    });
  });
}
