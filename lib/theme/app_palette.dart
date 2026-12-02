import 'package:material_ui/material_ui.dart';

/// The accent the owner picks (Profile → Appearance): the colour of
/// progress and live values (gauges, progress bars, streak days, chips).
enum AccentChoice {
  ice('Ice blue', Color(0xFF97CFFF)),
  mint('Mint', Color(0xFF7FE3C2)),
  amber('Amber', Color(0xFFFFC56B)),
  violet('Violet', Color(0xFFB9A3FF)),
  rose('Rose', Color(0xFFFF9EC0));

  const AccentChoice(this.label, this.color);

  final String label;
  final Color color;
}

/// The background tone: the colours of the backdrop behind every screen.
enum ToneChoice {
  navy(
    'Deep navy',
    base: Color(0xFF050709),
    top: Color(0xFF182233),
    mid: Color(0xFF0A0F17),
    glow: Color(0xFF2F4462),
    haze: Color(0xFF9AA1AA),
  ),
  graphite(
    'Graphite',
    base: Color(0xFF060606),
    top: Color(0xFF202226),
    mid: Color(0xFF0D0E10),
    glow: Color(0xFF383C42),
    haze: Color(0xFFA3A3A3),
  ),
  midnight(
    'Midnight',
    base: Color(0xFF04050C),
    top: Color(0xFF161B3B),
    mid: Color(0xFF090B1C),
    glow: Color(0xFF2E3370),
    haze: Color(0xFF9EA2C6),
  );

  const ToneChoice(
    this.label, {
    required this.base,
    required this.top,
    required this.mid,
    required this.glow,
    required this.haze,
  });

  final String label;
  final Color base; // the darkest, bottom of the screen
  final Color top; // the light at the top
  final Color mid; // the middle of the fade
  final Color glow; // the soft glows (top left, bottom right)
  final Color haze; // the grey haze, top right
}
