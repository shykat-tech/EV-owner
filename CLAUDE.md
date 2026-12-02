# EV Club: Flutter app

This file gives Claude Code the context for this project and **how to work with me (Shykat)**.
Read it fully before helping. The full feature spec with wireframes lives in the
"EV Owner Membership App — Features & User Flows" doc:
https://claude.ai/artifact/Pwu9r7JsgnCnoMwaBex829

---

## 1. How to work with me (most important)

I am learning Flutter and Dart while building this app. **I want to understand every line.**
I know React/TypeScript well; Flutter and Dart are new to me.

**Default mode: author and teacher.** Claude writes the code, then explains it.

- **Write and edit files in `lib/` and `test/` directly.** No need to ask before creating or changing code.
- **After writing code, explain it:** the new concepts first, then walk through each file and the important lines.
  Compare to React when it helps ("this is like `useState`…").
- Before finishing a step, run `flutter analyze` and `flutter test`; both must pass.
- **Keep CLAUDE.md up to date:** tick off finished phases/steps, record new decisions and new files.
- **Hint mode:** when I say "hint", point me in the right direction (widget name, docs link, which line is wrong) without giving the full solution.
- **When reviewing code I wrote myself:**
  1. Say what works and why.
  2. Point out bugs, then non-idiomatic Dart/Flutter, then style, in that order.
  3. Explain _why_ for each point. Compare to React when it helps ("this is like `useState`…").
  4. Keep suggested changes small. Show only the lines that change.
- **Build in large chunks: a whole phase per turn** (Shykat's choice, Dec 2026). Explain the new concepts of the whole chunk afterwards, grouped by topic.
- **Ask me 1–3 check questions** after a step ("Why does this need to be stateful?").
- **Link the official docs** (docs.flutter.dev, api.flutter.dev, dart.dev, pub.dev) for anything new.
- **Don't add packages without asking.** Tell me what a package does and why we need it, then I run `flutter pub add`.
- **Keep code readable over clever.** No advanced patterns before I need them.
- **Claude commits by itself** after each phase/step once `flutter analyze` and `flutter test` pass (see Git below).

---

## 2. The product

A club-style phone app for **EV owners in Bangladesh, any brand** (BYD, MG, Deepal, Audi, BMW and others),
plus a web panel (separate project, Next.js) for our team and car brands.
**Goal: owners feel like members of a private club.**

### Rules

- **No access to the car's systems.** Only the phone (GPS, sensors, notifications) and what the owner enters.
- **Prototype:** working and clickable is enough. **Fake data is fine** until Phase 8.
- If something is unclear, ask before building.

### App structure

**Splash screen (startup route, not a tab):** animated logo, then Onboarding (first launch) or Home.

- The brand logo shown is **controlled from the admin panel**. Our team enables brands there (several at once), and the app shows and animates the enabled brand's logo and name.
- Prototype (before Phase 8): hard-coded **BYD** as the enabled brand. Keep brand name + logo in one place (a `Brand` model / fake data) so swapping it later is just data, not code changes.
- **Which logo:** first launch (before onboarding) shows the **EV Club logo**. After onboarding, the splash shows the **owner's own brand** (the one picked in onboarding), as long as that brand is enabled; if it isn't, fall back to the EV Club logo.

**3 bottom tabs: Home · Garage · Rewards** (Shykat, Dec 2026). Club and Concierge open from Home (`/home/club`, `/home/concierge`). **Profile is not a tab:** the avatar + greeting on Home pushes `/profile` full screen over the tabs (Back returns to Home). **SOS lives on Profile.**

| Tab       | Contents                                                                                          |
| --------- | ------------------------------------------------------------------------------------------------- |
| Home      | Avatar + "Good morning/afternoon/evening" + first name (→ Profile), two-tone "Your BYD Seal, / at a glance.", gauge cards (document countdown, ৳/kWh, kWh, km) with car crops, car, next events (→ Club), Concierge card, Rewards card (next badge + progress → Rewards tab) |
| Garage    | Documents, charging log, charging map, trips                                                      |
| Rewards   | Streak card (flame, week strip, Log today → `/rewards/streak`), next badge, km + years, medal grids (distance, years, streak), partner rewards (`/rewards`, `/rewards/badge/:id`, `…/pass`) |
| (Club)    | From Home "See all": events, partner privileges                                                     |
| (Concierge) | From Home "Need anything?": chat with our team, quick requests, request status                  |
| (Profile) | "My Profile" (Shykat's reference): round glass back button, header card (`MemberAvatar` with ring, name, +880 number, member no.; → **Edit profile** `/profile/edit`: photo (camera/gallery/remove via image_picker), full name, mobile number; `OwnerNotifier.updateProfile`, `Owner.photoPath`), menu groups in glass cards (My Vehicle → `/profile/car`, Member pass, Rewards & badges, Emergency contacts), the SOS card, then Language, Notifications, Contact us, Sign out (red). Rows (~44 px): 18 px icon, label in bodyMedium (up to 60% wide), value in bodySmall soft white (the rest, right-aligned), 16 px white chevron, inset hairlines; header avatar 56 px, name titleMedium; 40 px glass back button. Was: big name, earned medals (→ Rewards), Show my QR (`/profile/pass`), **Emergency SOS** (hold 3 s), Car details (`/profile/car`: read-only car + number plate), emergency contacts, language, notifications, Sign out |

### Flows (screens in order)

1. **Sign-in (cinematic, Shykat Dec 2026):** our team creates the account in the admin panel (name, phone, member number, brand, model, colour). The owner only signs in: Splash → Welcome (glass "Sign in") → phone (must match an account, else "isn't registered") → OTP (any code works) → arrival scene (~2.6 s: "Welcome, Rahim." + own car glides in, then Home by itself). Welcome → OTP share one background video that never restarts: Welcome 0–3 s, Phone 3–6 s, OTP 6–10 s (to the end, lights on). The owner adds the number plate later in Profile → Car details (structured: area chips, class letters, number auto-formatted "12-3456").
2. **Rewards and badges (replaces the membership card, Shykat Dec 2026):** distance badges (100 km … 40,000 km, round medals) and years-with-the-car badges (1, 2, 3, 5, hexagonal), some with a partner reward (QR at the partner). Rewards tab `/rewards` (next up, km + years, medal grids, your rewards) → `/rewards/badge/:id` (drag-to-spin medal, earned date or progress, reward, Share) → `pass` (reward QR). A new unlock opens a full-screen celebration once (`/badge-unlocked/:id`). Birthday moment: later.
3. **Document reminders:** Garage → Documents list (expiry dates, due-soon highlighted) → Add document (type, photo, expiry date) → local notification 30 and 7 days before expiry.
4. **Charging:** Charging log (monthly BDT and kWh totals, sessions) → Log a session (date, station, kWh, cost BDT) → Charging map (fixed list of Dhaka stations, distance, Directions opens Google Maps). No live availability.
5. **Trips:** Trip list (total km) → Live trip (manual Start/End, route on map, timer, distance) → Summary (distance, time, avg speed). No battery data.
6. **SOS (on Profile):** Press and hold 3 s → 5 s countdown with Cancel → Help screen (location shared, Call 999, Request flatbed tow, Call concierge, "I am safe").
7. **Events:** Club tab → Event details (RSVP) → QR ticket (Add to calendar). Privileges follow the same pattern: offer → details → show card/QR.
8. **Concierge:** Quick requests → chat → request status (Sent → In progress → Done). Prototype uses a scripted reply after a few seconds.

### Decisions made

| Topic                          | Decision                                                    |
| ------------------------------ | ----------------------------------------------------------- |
| Community                      | Later. Not in the prototype.                                |
| Verification                   | Later. No upload step.                                      |
| Membership                     | No card. Everyone has a QR member pass; status is shown by badges. |
| Partner privileges and Moments | In the prototype.                                           |
| Panel users                    | Our team and car brands (brands see only their own owners). |
| Platform                       | Android only for now. iOS maybe later.                      |
| Accounts                       | Created by our team in the admin panel (incl. car). Owner signs in with phone + OTP; can only set the number plate. No self sign-up. |
| Km for badges                  | Odometer: admin sets delivery date + first reading; owner updates it (Car details). Total = last reading + trips recorded after it. Dates before a reading are estimated evenly from delivery. |
| Years badges                   | Count from the car's delivery date (fallback: joined date). |

---

## 3. Tech stack

| Part              | Choice                                                                                                                                                                  |
| ----------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| App               | Flutter (Dart), Android only                                                                                                                                            |
| Material widgets  | `material_ui` (official; since Flutter 3.47 Material lives here). Import `package:material_ui/material_ui.dart`, **not** the deprecated `package:flutter/material.dart` |
| Navigation        | `go_router` (since Phase 1b)                                                                                                                                            |
| State             | Riverpod (from Phase 3)                                                                                                                                                 |
| Local storage     | `shared_preferences` (simple values), more later if needed                                                                                                              |
| Notifications     | `flutter_local_notifications` (reminders); `firebase_messaging` later for push                                                                                          |
| Haptics           | Built-in `HapticFeedback`                                                                                                                                               |
| Location          | `geolocator` (foreground service for screen-off trips, later)                                                                                                           |
| Maps              | `flutter_map` with OpenStreetMap (no API key)                                                                                                                           |
| QR                | `qr_flutter` (wrapped in `QrBox`)                                                                                                                                       |
| Share             | `share_plus` (badge share, `shareBadge()`)                                                                                                                              |
| Video             | `video_player` (onboarding story video, 3 s per step)                                                                                                                             |
| Calendar / phone  | `add_2_calendar`, `url_launcher` (`tel:999`)                                                                                                                            |
| Backend (Phase 8) | Firebase or Supabase (not decided)                                                                                                                                      |
| Native (later)    | Kotlin platform channel for automatic driving detection                                                                                                                 |

Package name: `com.codesign.ev_club`.

### Android notes

- Ask notification permission **after onboarding**, not on first launch (Android 13+).
- Trips are manual in the prototype, so **no "Allow all the time" location** permission.
- Xiaomi, Oppo, Vivo and Realme kill background apps: use a foreground service for live trips (later).
- No direct SMS from the app; SOS SMS will go through the server (later).
- `AndroidManifest.xml`: app label "EV Club", `RECEIVE_BOOT_COMPLETED` + the plugin's two scheduled-notification receivers, `INTERNET`, coarse + fine location (while in use only), and `<queries>` for https links, `tel:` dialler and calendar INSERT.
- `android/app/build.gradle.kts`: `compileSdk = 37` and core library desugaring (`desugar_jdk_libs`) are set, both required by `flutter_local_notifications`. If a new package's build fails, run `flutter build apk --debug` in the terminal to see the real Gradle error.

---

## 4. Design direction (Phase 2)

- **Dark theme**, premium club feel. References: Movo (dark, serif headline, cinematic car photo), a dark loyalty-wallet app (metallic card + QR), Kestrel EV configurator (clean stat cards, side-view car).
- **Premium, Apple-level polish (Shykat, Dec 2026):** owners of EVs expect a premium product, so everything must look, feel and move like Apple's work. Every icon, card and segment matters.
- **Colour scheme (Shykat's reference, Dec 2026; replaces monochrome):** background: a vertical light from slate blue `backgroundTop #263447` through `backgroundMid #131B26` to blue-black **#050709**, a glow from the top left, a neutral grey haze top right (`backgroundHaze #9AA1AA` at 26%), and a soft glow from the bottom-right corner (`AppBackdrop`, `widgets/app_backdrop.dart`). Every page sits on it: Scaffolds and app bars are transparent, and the theme's page transition (`_OnBackdrop` in app_theme.dart) puts the backdrop behind each page; `MaterialApp.builder` adds it once more behind everything. **Deep tone (Shykat: premium, Awwwards-style, darker):** backdrop `backgroundTop #182233` → `backgroundMid #0A0F17` → #050709, glows at 32–38%, haze 15%. **Glass cards:** frosted cool white (`surfaceHigh` 6%, `surfaceHighest` 11% of #E6EEF8); `AppShapes.frostedCard()` (9% → 3% gradient from the top-left, 10% rim); **avatar** (no photo): `avatarLight #7DB6F2` → `avatarDeep #1C3557` with a white initial (`widgets/member_avatar.dart`); cool hairlines (#D6E4F5 at 14–16%); opaque slate `surface #111822` for sheets, snackbars, tooltips; opaque `surfaceRaised #18212D` for dialogs, the date picker and menus (the colour scheme's `surfaceContainerHigh/Highest` point at it, because Material draws dialogs with those; `datePickerTheme`: white circle for the chosen day, today ringed light blue). Tab bar keeps its layout; its glass is slate-tinted (`barGlassTint`). **Text** #EFEFEF / #9AA3AF / #5E6875. **Accent** grey #D2D2D2 (`AppAccent.mono`), buttons #EFEFEF on #050709. **Accent 2 (`AppColors.live`, default light blue #97CFFF, owner-selectable): ONLY progress and live values** (progress bars, Home gauge fills, streak days, medal progress line, slider). **Red only for SOS** (`AppColors.sos`) **and Sign out** (`AppColors.destructive`, as in the Profile reference); "due soon"/error stay bright white. Car picture keeps the car's colour; trip sectors stay greys.
- **Type (Shykat, Dec 2026): Sora + Inter.** Sora (300/400/600/700, `AppTheme.display`) for display, headline and titleLarge: hero numbers, large titles, screen titles, medal engravings. Inter (400/500/600, `AppTheme.sans`) for titleMedium/Small (row titles, app bar titles), body, labels, buttons. Set in `AppTheme._withDisplayFont`; screens keep using `textTheme.*`, never a family name. Apple's scale: Large Title 34, Title 26/21/19, Headline 16, Body 16, Callout 14.5, Footnote 12.5, Caption 11; big sizes tight (negative letter spacing), small ones slightly positive. Noto Sans Bengali is the fallback for both (also draws ৳). Fonts in `assets/fonts/` with their OFL licences in `assets/fonts/licenses/`.
- **Shapes:** continuous "squircle" corners everywhere (`AppShapes.continuous()` = `RoundedSuperellipseBorder`, `ClipRSuperellipse`), radii sm 10 / md 16 / lg 24 / xl 34; capsules for buttons, chips and the tab bar.
- **Icons:** only `AppIcons.*` (`lib/theme/app_icons.dart`): SF Symbols-style glyphs from the `cupertino_icons` font, named by meaning (`AppIcons.charging`, `.document`). Never Material `Icons.*`. Back/close buttons: a 40 px translucent glass circle (same glass as the tab bar) with the iOS chevron / xmark, set once in the theme (`actionIconTheme` → `GlassNavIcon`, widgets/glass_nav_icon.dart), so every AppBar gets it; `appBarTheme.leadingWidth` = 16 + 40 + 16 so the circle's left edge sits on the 16 px page padding.
- **Motion & feel:** no Material ripples (`NoSplash`, quiet press highlight); `Pressable` (sink to 0.97, spring back) on every tappable panel; screens open with a staggered fade-up (`staggered([...])` / `Reveal`, respects "Remove animations"); iOS page transitions (slide + edge-swipe back) on Android too; bouncy scrolling (`AppScrollBehavior`); one set of durations/curves in `AppMotion`.
- **Badge medals** are the hero component (`BadgeMedal`, `widgets/badge_medal.dart`, drawn with `CustomPainter`s). SHAPE = family (rounded hexagon = years, round = distance and streak). COLOUR + EMBLEM = stage (`BadgeTier` in club_badge.dart, Shykat Dec 2026): Bronze ★, Silver ★, Gold ♛, Royal (amethyst) ♛, Diamond (ice blue) ◆; palettes in `theme/badge_tiers.dart` (`TierColors.of(tier)`, `TierColors.locked`). Unlocked = rim in the tier's metal, face tinted with its dark tone, glowing emblem (`EmblemPainter`), value under it ("1K KM"), sheen; locked = graphite, faint emblem, light-blue progress line round the edge. Rewards page opens with "Your level" (highest earned tier; the emblem floats, its glow breathes, a light arc turns round its ring (`_RingPainter`), a `LightSweep` crosses the card; N of 16, what unlocks the next tier) and a tier legend; a prominent blue "Update odometer" capsule opens `showOdometerSheet` in place; "Your rewards" are ticket cards (`_RewardTicket` + `_TicketPainter`: tier-coloured stub with emblem, notches and dashed tear line, READY chip + Show QR, or progress bar + what unlocks it), ready ones first, then locked by progress. `LightSweep` lives in widgets/motion.dart. `SpinnableMedal`: drag to spin (spring physics), back shows "EV CLUB" + date.
- **Car image:** one neutral side-view image per model, tinted to the owner's colour (or a silhouette). Cinematic photo only on Welcome.
- **Per-screen directions (Shykat's picks, Dec 2026, from the design board https://claude.ai/artifact/1p4pc8kbtvWUzKmeXGzChW):**
  Welcome + Home = A _Graphite Glass_ · Garage = D _Configurator_ (bento tiles, big numbers, car from a second angle on a grid) · Charging log = B _Cinematic_ (giant ৳ number, hairline list) · Live trip = B (full-screen map, big clock, white round End button; red stays for SOS) · Club = B (event poster) + D's 14-day date strip · Concierge = B (chat-first: "How can we help?", chips, recent, message box) · Profile = B (big name, earned medals row, Show my QR) · SOS help = C (action cards, big red Call 999).
- **Home (Shykat's redesign, Dec 2026):** header (`MemberAvatar` + greeting, streak flame in amber→orange `flameTop/flameBottom` via ShaderMask, dim until today counts, bell) → **`HeroCarCard`** (`screens/home/hero_car_card.dart`: frosted card with a gradient rim and a light travelling round it every 9 s (`_GradientBorderPainter`, sweep gradient), document-status chip with a breathing dot (blue = valid, white = due/expired/none), car name, plate (wraps to 2 lines), the car on the right on a glowing elliptical platform (`_Platform`, breathing every ~8 s) and a faint light sweep across the card every 6 s; a hairline, then 4 highlights (icon on the caption's line): Odometer, Streak, Last charge, Next badge (its engraving, "25K km"); tap → My Vehicle. Uses `Car.sideImagePath` (`<image>_side.webp`) when it exists, else the normal photo) → **`GaugeRow`** (`gauge_cards.dart`, order Driven · This month · Charging price · Document; frosted cards; light-blue arcs/bars with a breathing glow) → **Coming up** (`event_cards.dart` `ComingUpRow`: one horizontal row, cards 80% wide: date tile, "You're going" chip, title, time · place, member face pile + "N going", the event icon huge and faint like a poster, a soft blue corner light) → Rewards → Concierge (last). Ambient loops use `AmbientLoop` (widgets/motion.dart), which stands still with "Remove animations". Needed: `assets/cars/byd_seal_side.webp` (side view).
- **Tab bar (Shykat, Dec 2026): frosted glass, tap OR swipe.** Swiping along the bar moves the white circle with the finger, ticks (haptic) per tab, snaps to the nearest on release (`_PillNavBarState`). `GlassCapsule` (`widgets/glass_capsule.dart`): blur σ 24 + saturation 1.4 (`ImageFilter.compose`), dark tint `barGlassTint` under a top-lit white gradient, 0.6 px rim `barGlassEdge`, true capsule. `PillNavBar` (68 px per tab) + the **Plan** button (`trailing`, same glass, directions icon + "Plan", tooltip "Plan a trip"; turns into a round icon-only button when the label doesn't fit, measured with `TextPainter`) are centred together inside one `BackdropGroup`. 3 tabs: Home, Garage (gauge icon), Rewards (rosette). A white circle slides to the selected tab (circles placed so the first/last sit exactly `_inset` from the ends) and the icon turns filled. Tooltips carry the names (tests use `find.byTooltip`). No blur, no border. Tabs are preloaded; screens cross-fade (`FadingBranches`). `AppSpacing.navBar` 96, `bottomClearance` 120.
- **Blur is opt-in** (`GlassPanel(blur: true)`), only over pictures/video (onboarding card, Home gauges, the tab bar + Plan button, which float over scrolling content); over plain black it costs a lot and adds nothing.
- **Cinematic onboarding:** `ShellRoute` → `OnboardingShell` + `CinematicBackdrop(stage)` behind Welcome/phone/OTP (stages 0–2; `lastStage` plays to the video's end). `assets/video/onboarding.mp4` (from Shykat's video: 720×1280, 10 s, audio removed, steering-wheel badges blurred with ffmpeg) plays `CinematicBackdrop.partFor(stage)` = 3 s per step, then holds (`_StoryVideo`: a `Timer` pauses at the part's end; forward continues seamlessly, back replays that part). `onboarding_poster.webp` (first frame) shows while loading, if the phone can't play it, and as a still when "Remove animations" is on (tests switch it on). No video/poster → drawn night-drive scene. Each step also pushes in slightly and darkens. Videos must be brand-neutral (no logos/badges) and licensed for app use. Steps = transparent screens with one glass card (`OnboardingStep`), page transition fade + rise (`_stepPage`); car and card are separate scenes (`_scenePage`, fade). `GlassButton` = "Apple glass" rounded box, only on Welcome.
- **Car pictures in the owner's colour:** `CarImage` uses `<image>_<colour>.webp` (e.g. `byd_seal_arctic_blue.webp`) if it exists, else recolours the base photo with a colour matrix (approximate). Used in the car picker carousel and on Home. Real brand photos are copyrighted: demo only; brands upload their own via the admin panel (Phase 9).
- **Second car angle:** `Car.angleImagePath` = `<image>_3q.webp` (three-quarter front). Missing → the Garage shows the side view mirrored. Needed: `assets/cars/byd_seal_3q.webp`.
- **No hard-coded colours, font sizes or spacing in screens.** Use `Theme.of(context).colorScheme` / `.textTheme`, and `AppSpacing` / `AppRadius`. Raw values live only in `lib/theme/`.
- **Car images:** `assets/cars/<brand>_<model>.webp`, transparent background, trimmed, ~1400 px wide WebP (keep each ~100 KB). Have: `byd_seal.webp`. `CarImage` falls back to a car icon if there's no image. Images are supplied by Shykat.

---

## 5. Folder structure

Grow into this; don't create empty folders early.

```
lib/
  main.dart              # runApp, MaterialApp / router
  app_shell.dart         # tabs + SOS (Phase 1)
  router.dart            # go_router config (Phase 1b)
  theme/                 # app_colors.dart, app_spacing.dart (AppSpacing, AppRadius), app_accent.dart (AppAccent), app_theme.dart (AppTheme.dark(), AppScrollBehavior), app_icons.dart (AppIcons)
  widgets/               # reusable: NumberPlateView (white BD plate), motion.dart (Pressable, Reveal, staggered), GlassPanel (optional borderColor), GlassIconButton, PillNavBar, CarImage, BadgeMedal + SpinnableMedal, EvClubLogo, SectionLabel, QrBox, DarkTileLayer + MapCredit (dark_map.dart), RouteMap, SosButton (buttons are styled via the theme, no AppButton)
  screens/
    home/ garage/ club/ concierge/ profile/ onboarding/ sos/
  models/                # owner.dart, car.dart (toJson/fromJson); later VehicleDocument, ChargingSession, Trip, Event…
  data/                  # emergency_numbers.dart, club_data.dart, charging_stations.dart, car_catalog.dart (brands, used by the splash), member_accounts.dart (fake admin-created accounts); repositories later
  providers/             # storage_provider (SharedPreferences, overridden in main), owner_provider (+ updatePlate), sign_in_provider, documents_provider
  services/              # notification_service.dart (+ notificationServiceProvider, overridden in main)
  (providers also: charging_provider, rsvp_provider, location_provider (+ LocationService), concierge_provider, trips_provider (trips + liveTrip))
  utils/                 # date_format.dart (formatDate, dateOnly, formatClock, formatDuration…), number_format.dart (formatNumber, formatTaka, formatKwh, formatKm)
```

### Data models (fake data until Phase 8)

- `Owner` (built): name, phone, memberNumber, joinedAt, car. Later: emergencyContacts, birthday.
- `CarBrand` (in car_catalog.dart): name, models, isEnabled (set from the admin panel later). Later: logoPath.
- `Car` (built): brand, model, bodyType, colourName, colour, imagePath, plate (`NumberPlate?`: area, series, number; `toString()` = "Dhaka Metro-GA 12-3456"). `withPlate()` / `Owner.withCar()` make copies.
- Accounts: `MemberAccounts` (`data/member_accounts.dart`, fake admin-created owners, `byPhone()`); `signInProvider` holds the account found on the Phone step until the arrival scene saves it to `ownerProvider`.
- `VehicleDocument` (built): id, type (enum `DocumentType` with label + icon), expiryDate, photoPath. `status(today)` → valid / dueSoon (≤ 30 days) / expired; `describe(today)` → "Due in 12 days".
- `ChargingSession` (built): id, date, stationName, kWh, costBdt. `ChargingSummary.of(sessions)` → totals. `ChargingStation` (in `data/charging_stations.dart`): name, area, lat/lng, powerKw.
- `Trip` (built, `models/trip.dart`): id, startedAt, endedAt, distanceKm, route (`List<LatLng>`, saved as [lat, lng] pairs), times (`List<DateTime>?`, one per route point, saved as ms; null for trips saved before Feature 5); `duration`, `averageSpeedKmh`, `title` ("Evening drive", "Road trip" ≥ 100 km). `LiveTrip`: the trip being recorded (startedAt, route, distanceKm, times). `TripTelemetry.of(trip)` (`models/trip_telemetry.dart`): smoothed speed trace, 3 equal-distance `Sector`s with times, top speed; null without times.
- `ClubEvent` (built, `models/club_event.dart`): id, title, startsAt, duration, place, description, goingCount, icon (photo later). RSVP state lives in `rsvpProvider`, not the event.
- `Privilege` (built, same file): id, partnerName, category, offer, details, icon.
- `ConciergeRequest` (built, `models/concierge_request.dart`): id, type (`RequestType` enum with label, icon and scripted messages), status (`RequestStatus`: sent, inProgress, done), createdAt, messages (`ChatMessage`: text, fromMember, sentAt).

---

## 6. Build phases

Mark the current phase. Update this list as we go.

- [x] **Phase 0: Setup.** Flutter, Android Studio, emulator, first "EV Club" screen.
- [x] **Phase 1a: Skeleton.** 5 tabs with `NavigationBar` + `IndexedStack` + `setState`, red SOS floating button (SnackBar for now).
      Files: `main.dart` (`EvClubApp`), `app_shell.dart` (`AppShell`), `screens/<tab>/<tab>_screen.dart` (placeholders). Tests in `test/widget_test.dart`.
- [x] **Phase 1b: Navigation.** Move to `go_router` with `StatefulShellRoute.indexedStack`; detail screens push on top of tabs.
      Routes in `router.dart` (`createRouter()`): `/home`, `/garage` (+ `/garage/documents`), `/club`, `/concierge`, `/profile`.
      `AppShell` is now stateless and gets the `StatefulNavigationShell` from go_router. New detail screens = child `GoRoute` under their tab, opened with `context.go('/tab/child')`.
- [x] **Phase 2: Design system.** Theme (colours, fonts, spacing), reusable widgets, custom fonts.
      Built: `AppTheme.dark()` (graphite, glass, white pills, accent from car colour), glass widgets, floating `PillNavBar`, `MemberCard`, `CarHero` with real car image.
      Home redesigned from Shykat's references: car hero + overlapping sheet with car title + plate chip, 4 stats, membership panel (mini card + "Show card"), "Coming up" pill rows (fake data).
      Tests: `test/theme_test.dart`; `test/widget_test.dart` includes a 360×740 phone-size overflow test.
- [x] **Phase 3: Splash + onboarding + card.** Animated brand-logo splash screen (startup route, not a tab), forms, Riverpod state, `shared_preferences`, card reveal animation.
      Routes: `/splash` → `/onboarding` (Welcome) → `phone` (name + +880 number) → `otp` (any 6 digits) → `car` (brand/model/colour chips, live accent) → `card` (flip-in reveal, "Enter the club" saves the owner). `routerProvider` redirects to onboarding until an owner is saved (`refreshListenable`).
      Splash: `TweenAnimationBuilder`; card reveal: `AnimationController` + `Interval`s. Brand logos are text wordmarks (`BrandWordmark`) until real logo files exist. Profile has "Restart onboarding (demo)".
      Not yet: full-screen card with QR (needs `qr_flutter`), notification permission (Phase 4).
- [x] **Phase 4: Garage.** Documents (image picker, date picker, local notifications) and charging log.
  - [x] 4.1 Documents: `/garage/documents` list (soonest first, amber = due soon, red = expired, swipe to delete + Undo) and `/garage/documents/add` (type chips, `showDatePicker`, photo via `image_picker` camera/gallery). `documentsProvider` saves to shared_preferences. Home "Coming up" shows the next expiring document.
        Known gap: photos stay in image_picker's cache folder (Android may clear it); copy to app storage with `path_provider` later.
  - [x] 4.2 Expiry reminders: `NotificationService` (`lib/services/notification_service.dart`) wraps `flutter_local_notifications` + `timezone` (Asia/Dhaka). Adding a document schedules reminders 30 and 7 days before expiry at 9 AM (`reminderTimes()`, past ones skipped, inexact alarms); deleting cancels them. Permission is asked at "Enter the club" (end of onboarding). Profile → Notifications sends a test notification. Initialised in main.dart and injected via `notificationServiceProvider` (tests use `FakeNotificationService` in `test/fakes.dart`).
        Note: Xiaomi etc. may block background reminders unless the user allows autostart (dontkillmyapp.com).
  - [x] 4.3 Charging log: `/garage/charging` (this month's kWh / ৳ / sessions / avg ৳ per kWh, sessions newest first, swipe to delete) and `/garage/charging/add` (date, station text + quick-pick chips from `DhakaStations`, kWh + ৳ with live ৳/kWh hint). `chargingProvider` + derived `thisMonthChargingProvider`. Garage tab is now a hub (Documents, Charging log, map, trips). Home's kWh and ৳ stats are real (km and trips still fake until Phase 7).
  - [x] 4.4 Charging map: `/garage/map`, `flutter_map` + OpenStreetMap tiles (darkened with `darkModeTileBuilder`, own `_MapCredit` attribution), `DhakaStations` markers, list sorted by distance from `currentLocationProvider` (FutureProvider, `geolocator`, null if no permission/GPS), station bottom sheet with Directions → Google Maps (`url_launcher`).
- [x] **Home extra: full-screen card.** `/home/card` → `MemberCardScreen` (card + `QrBox` with `EVCLUB:<memberNumber>`), reused for privileges with a `note`.
- [x] **Phase 5: Club.** Events, QR ticket, calendar, privileges.
      Club tab lists `ClubData.upcomingEvents()` (dates relative to today) + `ClubData.privileges`. `/club/event/:eventId` (path parameter) → details + RSVP (`rsvpProvider`, a saved `Set<String>`) → `/club/event/:eventId/ticket` (QR + Add to calendar via `add_2_calendar`, imported `as calendar`). `/club/privilege/:privilegeId` → details → `/club/privilege/:privilegeId/card`. Home "Coming up" shows the next event (and whether you're going).
- [x] **Home extra: milestone screen**: replaced by the badge celebration (new flow 2). Birthday still needs collecting (later).
- [x] **Phase 6: Concierge.** Chat UI, keyboard handling, scripted replies.
      Concierge tab: agent panel (`AgentAvatar`, "Ayesha"), 6 quick-request tiles (`RequestType` enum carries its scripted messages), "Your requests" with `StatusChip`. Tapping a tile starts a request and opens `/concierge/request/:requestId` (`RequestChatScreen`), which uses `parentNavigatorKey: rootNavigatorKey` to open **full screen over the tabs**. Chat: `StatusSteps` (Sent → In progress → Done), reversed `ListView` (sticks to the bottom), "Nadia is typing…", `_Composer` (TextField + `ValueListenableBuilder` send button).
      `conciergeProvider` (key 'concierge_requests') plays the script with `Timer`s: reply after `replyDelay` (3 s, → In progress), Done after `doneDelay` (10 s; not for "Something else"); timers are cancelled in `ref.onDispose`. Tests fast-forward with `tester.pump(delay)`.
      Known gap: if the app is closed before a scripted reply arrives, that reply never comes (fine for the prototype; real replies come from the backend in Phase 8).
- [x] **Phase 7: Trips + SOS.** Location permission, GPS, map, long-press + haptics, countdown, `tel:` link.
  - Location: `LocationService` (`providers/location_provider.dart`: `ensurePermission`, `current`, `track()` stream) behind `locationServiceProvider`; tests override it with `FakeLocationService` (`moveTo(point)`). `distanceKm` uses `Distance(roundResult: false)`: latlong2 rounds to whole km by default!
  - Trips: `/garage/trips` (total km, Start a trip / "Trip in progress", list, swipe to delete + Undo) → `/garage/trips/live` (`LiveTripScreen`: `RouteMap` following you via `MapController`, ticking clock, distance, avg speed, End trip) → `/garage/trips/:tripId` (`TripSummaryScreen`, route fitted with `CameraFit.coordinates`). `liveTripProvider` (`LiveTrip?`, listens to the GPS stream, keeps recording when you leave the screen) and `tripsProvider` (key 'trips') + `tripTotalsProvider` (record `(km, trips)`). Home's "Driven" and "Trips" stats are real now.
  - SOS: `SosButton` (hold 3 s, filling ring, haptics; a short tap shows a hint) → `context.push('/sos')` → `SosScreen` (5 s countdown with Cancel, then Help: location, Call 999 via `tel:`, Request flatbed tow = concierge tow request, Call concierge, "I am safe").
  - Known gaps: no foreground service yet, so Android may pause GPS when the screen is off during a trip. `EmergencyNumbers.concierge` is a placeholder number. "Location shared" is only shown, not sent (needs the Phase 8 backend). No emergency contacts yet.
- [ ] **New flow (Shykat, Dec 2026), one feature at a time:**
  - [x] 1. Admin-created accounts: sign-in = phone + OTP only (name/car/card-reveal steps removed), arrival scene, Profile → Car details with structured number plate, "Sign out". Files: `models/number_plate.dart`, `data/member_accounts.dart`, `providers/sign_in_provider.dart`, `screens/onboarding/arrival_screen.dart`, `screens/profile/car_details_screen.dart`, `widgets/number_plate_view.dart`. Router redirects `/onboarding/otp` and `/arrival` to Phone if no account was found (hot restart).
  - [x] 2. Rewards and badges instead of the membership card. Files: `models/club_badge.dart` (`ClubBadge`, `BadgeKind`, `BadgeReward`, `BadgeProgress.describe()`), `data/badge_catalog.dart`, `providers/badges_provider.dart` (pure `drivenKm()` / `computeBadges()`; `drivenKmProvider`, `badgesProvider`, `nextBadgeProvider` = first locked distance badge, `earnedBadgesProvider`, `seenBadgesProvider` (key 'seen_badges'; on first load marks existing badges seen, so sign-in doesn't celebrate), `newBadgesProvider`), `widgets/badge_medal.dart`, `screens/rewards/` (rewards, badge details, badge unlocked, `shareBadge`), `screens/profile/member_pass_screen.dart` (QR; also privileges `/…/privilege/:id/pass`). `Car` gained `deliveredAt` + `odometer` (`OdometerReading`) and `copyWith`; Car details has Delivered + Odometer (bottom sheet, can't go lower). `AppShell` (now `ConsumerStatefulWidget`) `listenManual(newBadgesProvider, fireImmediately)` → marks seen → pushes the celebration. Removed `MemberCard`, `MemberCardScreen`. Bottom sheets use `useRootNavigator: true` (else the tab bar covers them).
  - [x] 2b. Profile out of the tab bar (`/profile` top-level route, pushed from the avatar; `car` and `pass` under it, opened with `context.push`), Rewards tab, greeting on Home. Badge redesign (colour + one car part per badge): **on hold, Shykat will send his own design**; keep the current medals until then. Earlier style board for reference: https://claude.ai/artifact/2fgEBSwFNeda9dtykLrWQ9.
  - [x] 3. Daily streak. A day counts with a trip, a charge, or "Log today" (= odometer sheet, `showOdometerSheet()` in `widgets/odometer_sheet.dart`; `updateOdometer` also checks in). One rest day per 7 days; a second miss within 7 days ends it (forward scan: an ended streak never revives). Files: `models/streak.dart` (`Streak`, `StreakDay`, `StreakDayStatus`, `week`, `lastWeeks(n)`), `providers/streak_provider.dart` (pure `computeStreak()`; `checkInsProvider` key 'check_in_days'; derived `activeDaysProvider`, `streakProvider`), `widgets/streak_views.dart` (`StreakDot`, `StreakWeekStrip`, `StreakCalendar`), `screens/rewards/streak_screen.dart` (`/rewards/streak`). UI: Home flame capsule next to the bell (tooltip "Streak", dim until today is logged), Streak card on top of Rewards. Streak badges 7/30/100/365 days (`BadgeKind.streak`, round medal). 8 PM reminder (`scheduleStreakReminder`, channel 'streak_reminders', fixed id) when streak ≥ 2, synced by `AppShell` listening to `streakProvider`. Demo history per account (`MemberAccounts.demoActiveDays`, written at sign-in; Rahim 12 days/best 21, Nadia ~40 with rest days). Streak icon is a **flame** (`AppIcons.streak`/`streakFill`, Shykat).
  - [x] 4. Glass tab bar + Plan button (see Design: Tab bar). Plan → `/plan` (`screens/plan/plan_screen.dart`, top-level route pushed over the tabs): From ("Current location") / To fields with dot-line-pin markers and Swap, "Popular from Dhaka" (`data/destinations.dart`: `Destination` name, region, lat/lng, rough km), "Plan route" disabled until feature 6.
  - [x] 5. Trips as F1-style circuit cards (`screens/garage/trips_screen.dart`): season stats (km, trips, longest), each trip a `CircuitView` (`widgets/circuit_view.dart`: `CircuitGeometry.fit` = flatten, rotate to the principal axis, start on the left, Chaikin smoothing, scale; painter draws a ghost track then the route lighting up in 3 sector greys `AppColors.sector1/2/3` with a glowing head, chequered start, finish ring, S1–S3 labels; `replay` re-draws; "Remove animations" = finished; a route that never got 30 m from its start (`CircuitGeometry.isDrawable`) shows a dashed "No route recorded" placeholder; `computeMetrics()` can be walked only once, so it's turned into a list). Tap = accordion (one open): bigger circuit replays, start → end times, `SpeedTrace` (`widgets/speed_trace.dart`), sector tiles, Replay / Map (old summary) / Delete; swipe-to-delete stays. "Add sample trips" card on Trips when no trip has a drawable route: adds `DemoTrips.samples(now)` (5 drives, ids `demo-s1..5`, skipped if already there; they count towards km like real trips, so they can unlock badges). Demo trips per account (`data/demo_trips.dart`, written at sign-in, hand-drawn Dhaka routes with generated timings; days match the streak history). Name clash: import latlong2 with `show LatLng` where Flutter's `Path` is used.
  - [x] 6. Plan a trip. `/plan`: From = current GPS (fallback central Dhaka), To = search that filters `Destinations.popular` (free-text geocoding waits for Phase 8), "Battery now" slider 20–100% (default 80), Plan route enabled once a destination is picked (Swap removed). `/plan/route?to=<id>&battery=<n>` → `RouteScreen` (Shykat's redesign): `PlannedRouteMap` fills the screen (dark tiles, route draws itself with a glowing head, chargers pop in as reached, planned stops ringed; framed above the panel via `fitPadding`; © OpenStreetMap bottom-right just above the panel; light dark fades top and bottom), details in a dark frosted `DraggableScrollableSheet` (`_RouteSheet`: 44% → 24–90%, snaps) with summary (distance, driving, charges, arrival time + %), timeline (start → stops → destination), notes for offline estimate / portable charger, "Start this trip" pinned at the bottom over a fade (starts a live trip). Slider value bubble: light #EFEFEF with dark text (`sliderTheme`). Routing: `RouteService` (`services/route_service.dart`, OSRM public server via dart:io `HttpClient`, no package; ×1.25 traffic factor; thinned to 400 points; offline → straight-line estimate ×1.3 at 55 km/h, flagged) behind `routeServiceProvider` (tests: `FakeRouteService`). **Privacy: From/To coordinates go to OSRM; Phase 8 moves routing to our server.** Start: your GPS if inside Bangladesh (`isInBangladesh` box in plan_provider), else central Dhaka with a `startNote` (the emulator's default GPS is California). Route notes are yellow glass (`AppColors.caution #FFC94D`). Planner: `TripPlanner.plan` (`models/trip_plan.dart`, pure; arrival % never below 0): reserve 15%, charge to 80%, stop at the LAST charger in safe reach, charger power capped by the car's `maxDcKw` × 0.8, no charger in reach → portable stop at 2.3 kW. `tripPlanProvider` (`providers/plan_provider.dart`, `FutureProvider.autoDispose.family` keyed by the record `PlanRequest`). Car specs: `CarModelInfo.rangeKm` (real-world), `batteryKwh`, `maxDcKw`; `CarCatalog.modelOf(brand, model)`. Chargers: `DhakaStations` + `HighwayStations` (demo, along N1/N2/Padma road).
- [x] **Charging flow (Shykat, Dec 2026): estimate first, logging optional.** Most charging is at home and nobody logs every charge. `ChargeType` (home · portable · station) on `ChargingSession` (old saves = station). `ChargingSetup` (`models/charging_setup.dart`: wall box yes/no + 7/11 kW, portable yes/no (2.3 kW), home rate ৳/kWh default 10) in My Vehicle → "Charging at home" (`chargingSetupProvider`, key 'charging_setup'). `providers/charging_estimate_provider.dart` (pure + providers): `kmDrivenSince` (odometer rise + trips after the last reading), `monthCharging` (logged + estimated home charging = km × consumption − logged, at the home rate; consumption = battery ÷ range from the catalogue), `homeChargeSuggestion` (≥ 3 kWh used since the last charge, nothing logged today, not dismissed today). Odometer history: `odometerHistoryProvider` (storage only, key 'odometer_history', written by `updateOdometer`) + derived `odometerReadingsProvider` (adds the car's current reading; split so the owner never loops into it). UI: Home "Plugged in at home?" card (one tap logs a pre-filled home/portable charge; "Not now" hides it until tomorrow), Charging log headline "~৳2,050" (logged + estimated, ~ when estimated) with LOGGED / ESTIMATED tiles, `showQuickLogSheet` (Home · Portable pre-filled, Station → full form; picking a station fills the cost from `pricePerKwh`), Home gauges use the month totals. Use "~" not "≈": the bundled fonts have no ≈ glyph.
- [x] **Charging map: all Bangladesh.** `ChargingStation.region`; `DhakaStations` + `HighwayStations` + `CityStations` (Khulna, Rajshahi, Bogura, Mymensingh, more Chattogram/Sylhet/Cox's Bazar) = `ChargingStations.all` (also used by the planner). Filter chips `StationFilter` (All · Dhaka · Outside Dhaka · Chattogram · Cox’s Bazar · Sylhet · Khulna · Rajshahi); the map re-frames the filtered stations (`ValueKey(filter)` + `CameraFit`).
- [x] **Trips as map thumbnails (Shykat, Dec 2026; replaces the F1 circuits):** closed trip cards show `RouteSketch` (`widgets/route_sketch.dart`: no tiles, a slate ground with faint contour lines varied per trip (`seed`), the route fitted with `CircuitGeometry.fit`, start dot, end pin; Shykat: the tile thumbnails were too noisy); opening a card cross-fades to `RouteThumbnail` (`widgets/route_thumbnail.dart`: non-interactive flutter_map, dark tiles, white route line with a dark outline, start dot, end pin, framed to fit; "No route recorded" placeholder via `CircuitGeometry.isDrawable` / `NoRouteRecorded` in circuit_view.dart, which now only holds that geometry). Open card: bigger map, start → end, speed trace (no sector tiles), Full map / Delete. Home has a full-width "Start a trip" button (or "Trip in progress · x km") right above the gauges.
- [x] **Appearance (Profile → Appearance, `/profile/appearance`, Shykat Dec 2026):** accent `AccentChoice` (Ice blue · Mint · Amber · Violet · Rose) and background tone `ToneChoice` (Deep navy · Graphite · Midnight) in `theme/app_palette.dart`; Reduce motion; Haptics. `Appearance` model + `appearanceProvider` (key 'appearance'). main.dart watches it: `AppColors.apply(appearance)` (so `AppColors.live`, `backgroundTop/Mid`, `backdropBase`, glows are GETTERS, not const), `Haptics.enabled` (every vibration goes through `utils/haptics.dart`), reduce motion = `MediaQuery.disableAnimations` for the whole app (every animation already checks it). The theme rebuilds (canvasColor = tone base, live colour in progress/slider/switch) so every screen repaints; CustomPainters keep `accent = AppColors.live` and compare it in `shouldRepaint`. Light mode: not yet (would need every colour theme-aware). Switch rows toggle on a tap anywhere on the row.
- [ ] **NEXT (planned 2 Dec 2026, not started): admin-controlled app for the client pitch.** Full plan and open decisions in `docs/pitch-plan.md` (Supabase + `admin/` Next.js panel: brands with logos → models & colours → customers; app signs in against it, shows brand logo + car in its colour, offers the car colour as the accent). The app + panel are for a **pitch, not release**: build the fastest believable demo. Shykat will send more feature requests too.
- [ ] **Phase 8: Backend.** Firebase or Supabase: auth, database, realtime chat/SOS, push.
- [ ] **Phase 9: Web panel** (separate Next.js project). Includes brand management: enable/disable brands, upload logos; the app reads the enabled brands from the backend.
- [ ] **Phase 10: Release APK.** Signing, release build.
- [ ] **Phase 11: AI car detection (later).** Owner takes a photo in onboarding; AI detects brand/model and pre-fills the picker. Manual picker stays as the fallback.

The prototype is demo-ready after Phase 7.

---

## 7. Commands

```bash
flutter run                 # run on emulator/phone (r = hot reload, R = hot restart, q = quit)
flutter analyze             # lint, like ESLint; run before every commit
flutter test                # tests
flutter pub add <package>   # add a dependency (ask first, see section 1)
flutter clean && flutter pub get   # when builds act strangely
dart format lib             # format code
```

## 8. Git

- Remote: `origin` → https://github.com/shykat-tech/EV-owner.git, default branch `main`.
- Commit after each working step, small and focused. Run `flutter analyze` first.
- Message style: short imperative summary, e.g. `Add bottom navigation with 5 tabs`.
- **Claude commits** (after analyze + tests pass). **Shykat pushes** (`git push`): Claude's shell has no GitHub login.

```bash
git status                  # what changed
git add -A && git commit -m "Add bottom navigation with 5 tabs"
git push -u origin main     # first push; afterwards just `git push`
```

## 9. Code conventions

- Follow Effective Dart. File names `snake_case.dart`, classes `PascalCase`, variables `camelCase`.
- One screen widget per file. Small private widgets (`_Header`) can live in the same file.
- Use `const` constructors wherever possible.
- Prefer `StatelessWidget`; use `StatefulWidget` only for local UI state (until Riverpod in Phase 3).
- No `print()` in committed code; use `debugPrint` while learning.
- `flutter analyze` must pass with no warnings before committing.

Although our app will release for android, but the owners will enough premium that's why they afford a Electric viacle, So in our app we also need to add premium feel, premium touch like how apple has done to their products, the UI animations, smoothness, borders, border radius, font size, font family, color scheme (from dynamic to keep single color) which will go best with the app -- we will stick to one color, everything needs, looks, feels premium and smooth, every icon matters, every card matters, every segment matters
