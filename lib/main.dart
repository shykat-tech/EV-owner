import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'providers/onboarding_provider.dart';
import 'providers/owner_provider.dart';
import 'providers/storage_provider.dart';
import 'router.dart';
import 'services/notification_service.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

// `async`: main waits for the phone storage before starting the app.
Future<void> main() async {
  // Needed before using plugins (like shared_preferences) in main().
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final notifications = NotificationService();
  await notifications.init();

  runApp(
    // ProviderScope: where all Riverpod state lives (like a React <Provider>).
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        notificationServiceProvider.overrideWithValue(notifications),
      ],
      child: const EvClubApp(),
    ),
  );
}

/// The root widget. Sets up the app title, theme and router.
///
/// A ConsumerWidget: like a StatelessWidget, but its build() also gets
/// `ref`, to read providers.
class EvClubApp extends ConsumerWidget {
  const EvClubApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    // The accent colour comes from the owner's car colour:
    // 1. the saved owner's car, or
    // 2. the colour being picked right now in onboarding (live preview), or
    // 3. the EV Club default (copper).
    final ownerColour = ref.watch(ownerProvider)?.car.colour;
    final pickedColour = ref.watch(
      onboardingProvider.select((draft) => draft.colour?.colour),
    );
    final accentSource = ownerColour ?? pickedColour ?? AppColors.defaultAccent;

    return MaterialApp.router(
      title: 'EV Club',
      debugShowCheckedModeBanner: false,
      // When accentSource changes, MaterialApp animates to the new theme.
      theme: AppTheme.dark(accentSource: accentSource),
      routerConfig: router,
    );
  }
}
