import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Spacing scale (an 4-pt grid, like Apple's). Use these for padding,
/// margins and gaps, never raw numbers like `SizedBox(height: 16)`.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  /// Height the floating tab bar + SOS row takes at the bottom
  /// (64 bar + 16 gap below + 16 breathing room above).
  static const double navBar = 96;

  /// Extra space at the bottom of scrolling screens, so the floating
  /// tab bar and SOS row never cover the last item.
  static const double bottomClearance = 120;
}

/// Corner radius scale. Used with continuous ("squircle") corners, see
/// [AppShapes]: the radius flows smoothly into the straight edge, like
/// iPhone app icons, instead of a circle arc glued onto a line.
class AppRadius {
  AppRadius._();

  static const double sm = 10; // small chips, tags
  static const double md = 16; // inputs, small tiles
  static const double lg = 24; // cards, panels
  static const double xl = 34; // sheets, big cards

  /// Fully rounded ends (capsule / pill shape).
  static const double pill = 999;
}

/// Shapes with Apple's continuous corners.
abstract final class AppShapes {
  /// A card / panel shape: superellipse corners, optional hairline edge.
  static RoundedSuperellipseBorder continuous(
    double radius, {
    BorderSide side = BorderSide.none,
  }) {
    return RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(radius),
      side: side,
    );
  }

  /// A frosted glass card (Profile reference): cool white, brighter at
  /// the top-left, with a faint light rim on continuous corners.
  static ShapeDecoration frostedCard([double radius = AppRadius.lg]) {
    return ShapeDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.cardTop, AppColors.cardBottom],
      ),
      shape: continuous(
        radius,
        side: const BorderSide(color: AppColors.cardEdge, width: 0.8),
      ),
    );
  }

  /// Only the top corners rounded (bottom sheets).
  static RoundedSuperellipseBorder sheet = RoundedSuperellipseBorder(
    borderRadius: const BorderRadius.vertical(
      top: Radius.circular(AppRadius.xl),
    ),
  );
}

/// Motion: one set of durations and curves for the whole app, so every
/// animation feels like part of the same product.
abstract final class AppMotion {
  /// Taps, toggles, small state changes.
  static const quick = Duration(milliseconds: 180);

  /// Things moving into place (cards, pills, sheets).
  static const standard = Duration(milliseconds: 320);

  /// Screen-level entrances.
  static const slow = Duration(milliseconds: 520);

  /// Apple-like ease: fast start, long gentle settle.
  static const Curve ease = Curves.easeOutCubic;

  /// Slight overshoot, for things that "land" (press release, pills).
  static const Curve spring = Curves.easeOutBack;
}
