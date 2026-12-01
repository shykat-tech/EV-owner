import 'package:material_ui/material_ui.dart';

/// Every colour in the app. Screens never use `Color(...)` or `Colors.x`
/// directly: they use `Theme.of(context).colorScheme` (preferred) or these.
///
/// Graphite + frosted glass + white pills, with one accent colour
/// that comes from the owner's car.
class AppColors {
  // Private constructor: nobody can create an AppColors object.
  // The class is only a namespace for the constants below.
  AppColors._();

  // Backgrounds, from darkest to lightest (graphite, not pure black).
  static const Color background = Color(0xFF0A0A0C); // screen background
  static const Color surface = Color(0xFF141416); // sheets, nav bar
  static const Color surfaceHigh = Color(0xFF1C1C1F); // snackbars, raised
  static const Color studioLight = Color(0xFF3A3A40); // light behind the car

  // Frosted glass: white at low opacity, so the background shows through.
  // 0x0D = 5% opacity, 0x1A = 10% opacity.
  static const Color glass = Color(0x0DFFFFFF);
  static const Color glassBorder = Color(0x1AFFFFFF);

  // Shadows (black at 60% opacity).
  static const Color shadow = Color(0x99000000);

  // White pill buttons (like the references) and the text on them.
  static const Color pill = Color(0xFFF5F5F5);
  static const Color onPill = Color(0xFF161618);

  // The accent is NOT fixed: it is made from the owner's car colour
  // (see app_accent.dart). This copper is only the EV Club default,
  // used before onboarding, when we don't know the car yet.
  static const Color defaultAccent = Color(0xFFB87333);

  // Text.
  static const Color textPrimary = Color(0xFFF5F5F5);
  static const Color textSecondary = Color(0xFF9A9AA0); // muted, labels

  // "Due soon" warnings (amber), e.g. a document expiring this month.
  static const Color warning = Color(0xFFF2A93B);

  // Metallic member card (Wallet style): brushed silver, tinted a little
  // toward the car colour in MemberCard, a gold chip, dark text.
  static const Color silverLight = Color(0xFFD9DEE5);
  static const Color silverMid = Color(0xFF8E9AAA);
  static const Color silverDark = Color(0xFF4D5A6B);
  static const Color metalSheen = Color(0x66FFFFFF);
  static const Color onMetal = Color(0xFF12161C);
  static const Color chipGoldLight = Color(0xFFE8D8A8);
  static const Color chipGoldDark = Color(0xFFB89A5A);

  // SOS / errors.
  static const Color sos = Color(0xFFE53935);
  static const Color onSos = Color(0xFFFFFFFF);
}
