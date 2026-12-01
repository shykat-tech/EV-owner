import 'package:material_ui/material_ui.dart';

/// Every raw colour in the app lives here. Screens never use hex values;
/// they use `Theme.of(context).colorScheme`, [AppAccent], or these tokens.
///
/// The palette follows Apple's dark appearance: true black for OLED
/// screens, a few carefully stepped greys for raised surfaces, hairline
/// borders, and ONE accent colour: Champagne.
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

  // THE accent: Champagne. One colour for the whole app, whatever car the
  // owner drives: warm metal, like a fine watch case. Light → base → deep
  // make the gradients (member card, highlights).
  static const Color champagneLight = Color(0xFFEAD7AE);
  static const Color champagne = Color(0xFFC9A96E);
  static const Color champagneDeep = Color(0xFF8A6D3B);
  static const Color onChampagne = Color(0xFF1A140A); // text on champagne

  // Text (Apple's label colours on black).
  static const Color textPrimary = Color(0xFFF5F5F7);
  static const Color textSecondary = Color(0xFF98989D); // labels, captions
  static const Color textTertiary = Color(0xFF636366); // hints, disabled

  // "Due soon" warnings (amber), e.g. a document expiring this month.
  static const Color warning = Color(0xFFFFB340);

  // Metallic member card: brushed platinum, warmed a little toward the
  // champagne in MemberCard, a gold chip, dark text.
  static const Color silverLight = Color(0xFFE3E3E6);
  static const Color silverMid = Color(0xFF9A9AA0);
  static const Color silverDark = Color(0xFF55555B);
  static const Color metalSheen = Color(0x66FFFFFF);
  static const Color onMetal = Color(0xFF141416);
  static const Color chipGoldLight = Color(0xFFEFDFB5);
  static const Color chipGoldDark = Color(0xFFB8955A);

  // SOS / errors: Apple's system red. Never used for anything else.
  static const Color sos = Color(0xFFFF453A);
  static const Color onSos = Color(0xFFFFFFFF);
}
