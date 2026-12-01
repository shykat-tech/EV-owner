import 'package:material_ui/material_ui.dart';

/// Every raw colour in the app lives here. Screens never use hex values;
/// they use `Theme.of(context).colorScheme`, [AppAccent], or these tokens.
///
/// The palette follows Apple's dark appearance: true black for OLED
/// screens, a few carefully stepped greys for raised surfaces, hairline
/// borders, and no colour at all except SOS red: a monochrome app.
class AppColors {
  AppColors._();

  // Backgrounds, from the bottom layer up (like iOS system backgrounds).
  static const Color background = Color(0xFF000000); // true black (OLED)
  static const Color surface = Color(0xFF111113); // sheets, tab bar
  static const Color surfaceHigh = Color(0xFF1C1C1E); // raised cards, snackbars
  static const Color surfaceHighest = Color(0xFF2C2C2E); // pressed, inputs

  // The floating tab bar and SOS circle: a solid soft graphite.
  static const Color navBar = Color(0xFF232325);

  // The "studio" grey behind car pictures.
  static const Color studioLight = Color(0xFF3A3A3C);

  // Frosted glass: a whisper of white over the blur, and a hairline edge.
  static const Color glass = Color(0x0FFFFFFF); // 6% white
  static const Color glassBorder = Color(0x1FFFFFFF); // 12% white
  static const Color hairline = Color(0x2EFFFFFF); // 18%: separators
  static const Color pressed = Color(0x14FFFFFF); // 8%: press highlight

  // Shadows (black at 60% opacity).
  static const Color shadow = Color(0x99000000);

  // Primary buttons: white capsules with near-black text (Apple style).
  static const Color pill = Color(0xFFF5F5F7);
  static const Color onPill = Color(0xFF1D1D1F);

  // THE accent: monochrome. EV Club uses only black, white and greys;
  // "accent" means the brightest tone (white), with a silver gradient
  // (white → light grey → mid grey) for the member card and highlights.
  static const Color accentLight = Color(0xFFFFFFFF);
  static const Color accent = Color(0xFFE5E5EA);
  static const Color accentDeep = Color(0xFF8E8E93);
  static const Color onAccent = Color(0xFF111113); // text on the accent

  // Text (Apple's label colours on black).
  static const Color textPrimary = Color(0xFFF5F5F7);
  static const Color textSecondary = Color(0xFF98989D); // labels, captions
  static const Color textTertiary = Color(0xFF636366); // hints, disabled

  // "Due soon" emphasis: monochrome, so it's the brightest white (the
  // text says what's wrong). Only SOS is ever red.
  static const Color warning = Color(0xFFFFFFFF);

  // Metallic member card: brushed platinum, warmed a little toward the
  // the accent in MemberCard, a silver chip, dark text.
  static const Color silverLight = Color(0xFFE3E3E6);
  static const Color silverMid = Color(0xFF9A9AA0);
  static const Color silverDark = Color(0xFF55555B);
  static const Color metalSheen = Color(0x66FFFFFF);
  static const Color onMetal = Color(0xFF141416);
  static const Color chipLight = Color(0xFFE8E8EC); // silver card chip
  static const Color chipDark = Color(0xFF8E8E93);

  // SOS: Apple's system red, the ONLY colour in the app. Used directly
  // (AppColors.sos) by the SOS button and screens, never for anything else.
  static const Color sos = Color(0xFFFF453A);
  static const Color onSos = Color(0xFFFFFFFF);
}
