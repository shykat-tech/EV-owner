import 'package:material_ui/material_ui.dart';

import '../models/appearance.dart';
import 'app_palette.dart';

/// Every raw colour in the app lives here. Screens never use hex values;
/// they use `Theme.of(context).colorScheme`, [AppAccent], or these tokens.
///
/// The palette (Shykat's reference, Dec 2026): a deep blue-black
/// background (#050709) with a slate-blue glow from the top ([AppBackdrop]),
/// translucent slate glass for cards, cool white text (#EFEFEF), a grey
/// accent (#D2D2D2), and light blue (#97CFFF) only for progress and live
/// values. SOS stays red.
class AppColors {
  AppColors._();

  // Backgrounds, from the bottom layer up.
  static const Color background = Color(0xFF050709); // blue-black
  // --- Chosen in Profile → Appearance ----------------------------------
  // These read the owner's choice (set by [apply], from main.dart), so
  // they're getters, not constants: they can't be used in `const` code.
  static AccentChoice _accent = AccentChoice.ice;
  static ToneChoice _tone = ToneChoice.navy;

  /// Called by main.dart whenever the appearance setting changes.
  static void apply(Appearance appearance) {
    _accent = appearance.accent;
    _tone = appearance.tone;
  }

  /// Accent 2: ONLY progress and live values (progress bars, gauge
  /// fills, streak days, chips). Ice blue by default.
  static Color get live => _accent.color;

  /// The backdrop's vertical light (deep tones, Shykat: "same colour,
  /// deeper, premium"), from the chosen background tone.
  static Color get backgroundTop => _tone.top;
  static Color get backgroundMid => _tone.mid;
  static Color get backdropBase => _tone.base;

  /// A neutral grey haze in the top-right corner (the reference's grey
  /// tone: grey, not blue, so it softens the slate).
  static Color get backgroundHaze => _tone.haze;

  /// The glow at the top of every screen: slate blue, fading to black.
  static const Color backgroundGlow = Color(0xFF22324A);
  static Color get backgroundGlowSoft => _tone.glow;

  /// Opaque slate: things that float over everything (sheets, snackbars,
  /// tooltips), where see-through would hurt reading.
  static const Color surface = Color(0xFF111822);

  /// Opaque, a step up from [surface]: dialogs and pickers (date,
  /// time) and menus, which must never be see-through.
  static const Color surfaceRaised = Color(0xFF18212D);

  // Glass cards: a frosted cool white over the backdrop, so the glow
  // behind shows through (lighter near the top, darker lower down).
  static const Color surfaceHigh = Color(0x10E6EEF8); // 6% cool white
  static const Color surfaceHighest = Color(0x1CE6EEF8); // 11%: pressed, inputs

  /// Frosted card (Profile reference): brighter at the top-left, fading
  /// towards the bottom-right, with a faint light rim.
  static const Color cardTop = Color(0x17E6EEF8); // 9%
  static const Color cardBottom = Color(0x07E6EEF8); // 3%
  static const Color cardEdge = Color(0x1AE6EEF8); // 10%

  // The floating tab bar: kept for reference (the bar is glass now).
  static const Color navBar = Color(0xFF17202B);

  // The "studio" light behind car pictures and celebrations: slate.
  static const Color studioLight = Color(0xFF2A3A50);

  // Frosted glass: a whisper of cool white over the blur, a hairline edge.
  static const Color glass = Color(0x0FD6E4F5); // 6%
  static const Color glassBorder = Color(0x24D6E4F5); // 14%

  // Bar glass (tab bar, Plan button): a slate tint keeps icons readable
  // over bright pictures, a cool white gradient lights it from the top.
  static const Color barGlassTint = Color(0x8C17202B); // 55% slate
  static const Color barGlassTop = Color(0x24D6E4F5); // 14%
  static const Color barGlassBottom = Color(0x08D6E4F5); // 3%
  static const Color barGlassEdge = Color(0x33D6E4F5); // 20%: the rim
  static const Color hairline = Color(0x29D6E4F5); // 16%: separators
  static const Color pressed = Color(0x14D6E4F5); // 8%: press highlight

  // Shadows (blue-black at 60% opacity).
  static const Color shadow = Color(0x99050709);

  // Primary buttons: white capsules with blue-black text.
  static const Color pill = Color(0xFFEFEFEF);
  static const Color onPill = Color(0xFF050709);

  // The accent: grey (#D2D2D2), with a white → grey gradient for
  // highlights and the avatar.
  static const Color accentLight = Color(0xFFFFFFFF);
  static const Color accent = Color(0xFFD2D2D2);
  static const Color accentDeep = Color(0xFF8A929E);
  static const Color onAccent = Color(0xFF050709); // text on the accent

  /// Warnings that need your attention (route notes): amber, shown as
  /// yellow glass (a tint + rim). Not red: red is SOS only.
  static const Color caution = Color(0xFFFFC94D);

  /// The streak flame: warm amber to orange (Shykat: the fire has colour).
  static const Color flameTop = Color(0xFFFFC14D);
  static const Color flameBottom = Color(0xFFFF5F1F);

  /// The avatar (when there's no photo): light blue into deep blue.
  static const Color avatarLight = Color(0xFF7DB6F2);
  static const Color avatarDeep = Color(0xFF1C3557);

  // Text: cool white, and cool blue-greys for the quieter levels.
  static const Color textPrimary = Color(0xFFEFEFEF);
  static const Color textSecondary = Color(0xFF9AA3AF); // labels, captions
  static const Color textTertiary = Color(0xFF5E6875); // hints, disabled

  // "Due soon" emphasis: monochrome, so it's the brightest white (the
  // text says what's wrong). Only SOS is ever red.
  static const Color warning = Color(0xFFFFFFFF);

  // Brushed silver: badge medals (rim, engraving).
  static const Color silverLight = Color(0xFFE3E3E6);
  static const Color silverMid = Color(0xFF9A9AA0);
  static const Color silverDark = Color(0xFF55555B);
  static const Color metalSheen = Color(0x66FFFFFF);

  // Trip circuits: the three sectors (S1, S2, S3) in three greys, bright,
  // dim, mid, so the sectors read apart (F1 uses colours here; we will
  // too when the app leaves monochrome).
  static const Color sector1 = Color(0xFFFFFFFF);
  static const Color sector2 = Color(0xFF8E8E93);
  static const Color sector3 = Color(0xFFC7C7CC);
  static const Color circuitGhost = Color(0x14FFFFFF); // 8%: the unlit track

  // SOS: Apple's system red, the ONLY colour in the app. Used directly
  // (AppColors.sos) by the SOS button and screens, never for anything else.
  static const Color sos = Color(0xFFFF453A);

  /// Destructive actions (Sign out), as in Shykat's Profile reference:
  /// the same red as SOS, used only for these two.
  static const Color destructive = Color(0xFFFF453A);
  static const Color onSos = Color(0xFFFFFFFF);
}
