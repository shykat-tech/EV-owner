/// Spacing scale. Use these for padding, margins and gaps,
/// never raw numbers like `SizedBox(height: 16)` in screens.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  /// Height the floating tab bar + SOS row takes at the bottom
  /// (56 bar + 16 gap below + 16 breathing room above).
  static const double navBar = 88;

  /// Extra space at the bottom of scrolling screens, so the floating
  /// tab bar and SOS row never cover the last item.
  static const double bottomClearance = 112;
}

/// Corner radius scale.
class AppRadius {
  AppRadius._();

  static const double sm = 8;
  static const double md = 14;
  static const double lg = 22;
  static const double xl = 32;

  /// Fully rounded ends (capsule / pill shape).
  static const double pill = 999;
}
