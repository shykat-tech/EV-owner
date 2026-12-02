import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'providers/storage_provider.dart';
import 'router.dart';
import 'services/notification_service.dart';
import 'widgets/app_backdrop.dart';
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

    return MaterialApp.router(
      title: 'EV Club',
      debugShowCheckedModeBanner: false,
      // One dark theme for every owner (blue-black, slate glass).
      theme: AppTheme.dark(),
      // Bouncy, glow-free scrolling everywhere (iOS feel).
      scrollBehavior: const AppScrollBehavior(),
      routerConfig: router,
      // The backdrop once more, behind everything: full-screen scenes
      // with their own transition (arrival, badge unlock) sit on it.
      builder: (context, child) =>
          AppBackdrop(child: child ?? const SizedBox.shrink()),
    );
  }
}
