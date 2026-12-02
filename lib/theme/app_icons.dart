import 'package:material_ui/material_ui.dart';

/// Every icon in EV Club, in one place, from ONE family: Apple's
/// SF Symbols style (the `cupertino_icons` font, already a dependency).
///
/// Screens never use Material's `Icons.*`: they use `AppIcons.*`, named by
/// meaning ("charging", "document"), so changing an icon is one line here.
///
/// IconData = (code point in the font, font name). These code points come
/// from the cupertino_icons font's own list.
abstract final class AppIcons {
  static const _font = 'CupertinoIcons';
  static const _package = 'cupertino_icons';

  // Each icon is a `const`: Flutter keeps only the glyphs we use
  // ("icon tree shaking"), so the font adds almost nothing to the app.

  // --- Tabs (outline, and filled for the selected tab) ------------------
  static const home = IconData(
    0xf447,
    fontFamily: _font,
    fontPackage: _package,
  ); // house
  static const homeFill = IconData(
    0xf6ca,
    fontFamily: _font,
    fontPackage: _package,
  ); // house, filled
  static const garage = IconData(
    0xf686,
    fontFamily: _font,
    fontPackage: _package,
  ); // gauge: the car's dashboard
  static const garageFill = IconData(
    0xf686,
    fontFamily: _font,
    fontPackage: _package,
  ); // same glyph (there is no filled gauge)
  static const club = IconData(
    0xf740,
    fontFamily: _font,
    fontPackage: _package,
  ); // two people
  static const clubFill = IconData(
    0xf741,
    fontFamily: _font,
    fontPackage: _package,
  ); // two people, filled
  static const concierge = IconData(
    0xf8bc,
    fontFamily: _font,
    fontPackage: _package,
  ); // two chat bubbles
  static const conciergeFill = IconData(
    0xf8bd,
    fontFamily: _font,
    fontPackage: _package,
  ); // two chat bubbles, filled
  static const profile = IconData(
    0xf47d,
    fontFamily: _font,
    fontPackage: _package,
  ); // person
  static const profileFill = IconData(
    0xf47e,
    fontFamily: _font,
    fontPackage: _package,
  ); // person, filled

  // --- Navigation & actions ----------------------------------------------
  static const chevronRight = IconData(
    0xf3d3,
    fontFamily: _font,
    fontPackage: _package,
    matchTextDirection: true,
  );
  static const chevronLeft = IconData(
    0xf3d2,
    fontFamily: _font,
    fontPackage: _package,
    matchTextDirection: true,
  );
  static const close = IconData(
    0xf404,
    fontFamily: _font,
    fontPackage: _package,
  ); // xmark
  static const add = IconData(0xf489, fontFamily: _font, fontPackage: _package);
  static const arrowUp = IconData(
    0xf366,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const arrowRight = IconData(
    0xf50a,
    fontFamily: _font,
    fontPackage: _package,
    matchTextDirection: true,
  );
  static const check = IconData(
    0xf3fd,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const delete = IconData(
    0xf4c4,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const play = IconData(
    0xf488,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const stop = IconData(
    0xf82b,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const directions = IconData(
    0xf51e,
    fontFamily: _font,
    fontPackage: _package,
  ); // arrow turning up-right
  static const navigation = IconData(
    0xf6f3,
    fontFamily: _font,
    fontPackage: _package,
  ); // location arrow, filled
  static const myLocation = IconData(
    0xf7ca,
    fontFamily: _font,
    fontPackage: _package,
  ); // crosshair
  static const swap = IconData(
    0xf51f,
    fontFamily: _font,
    fontPackage: _package,
  ); // arrow up + arrow down (From ⇄ To)
  static const qrCode = IconData(
    0xf78c,
    fontFamily: _font,
    fontPackage: _package,
  );

  // --- The car & driving --------------------------------------------------
  static const car = IconData(0xf2c1, fontFamily: _font, fontPackage: _package);
  static const charging = IconData(
    0xf593,
    fontFamily: _font,
    fontPackage: _package,
  ); // bolt
  static const chargingFill = IconData(
    0xf598,
    fontFamily: _font,
    fontPackage: _package,
  ); // bolt, filled (map pins)
  static const route = IconData(
    0xf703,
    fontFamily: _font,
    fontPackage: _package,
  ); // map
  static const map = IconData(0xf703, fontFamily: _font, fontPackage: _package);
  static const speed = IconData(
    0xf7f5,
    fontFamily: _font,
    fontPackage: _package,
  ); // speedometer
  static const timer = IconData(
    0xf868,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const place = IconData(
    0xf455,
    fontFamily: _font,
    fontPackage: _package,
  ); // placemark

  // --- Documents ----------------------------------------------------------
  static const document = IconData(
    0xf638,
    fontFamily: _font,
    fontPackage: _package,
  ); // doc with text
  static const folder = IconData(
    0xf434,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const insurance = IconData(
    0xf5cd,
    fontFamily: _font,
    fontPackage: _package,
  ); // shield with checkmark
  static const fitness = IconData(
    0xf5cb,
    fontFamily: _font,
    fontPackage: _package,
  ); // seal with checkmark
  static const licence = IconData(
    0xf616,
    fontFamily: _font,
    fontPackage: _package,
  ); // card
  static const camera = IconData(
    0xf3f5,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const addPhoto = IconData(
    0xf3f6,
    fontFamily: _font,
    fontPackage: _package,
  ); // camera, filled
  static const gallery = IconData(
    0xf76a,
    fontFamily: _font,
    fontPackage: _package,
  ); // photo on rectangle
  static const photo = IconData(
    0xf767,
    fontFamily: _font,
    fontPackage: _package,
  );

  // --- Club & concierge ---------------------------------------------------
  static const calendar = IconData(
    0xf5b0,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const calendarAdd = IconData(
    0xf5b2,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const ticket = IconData(
    0xf916,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const people = IconData(
    0xf47b,
    fontFamily: _font,
    fontPackage: _package,
  ); // three people
  static const gift = IconData(
    0xf689,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const tag = IconData(0xf48c, fontFamily: _font, fontPackage: _package);
  static const hotel = IconData(
    0xf588,
    fontFamily: _font,
    fontPackage: _package,
  ); // double bed
  static const dining = IconData(
    0xf7e8,
    fontFamily: _font,
    fontPackage: _package,
  ); // sparkles
  static const nature = IconData(
    0xf91d,
    fontFamily: _font,
    fontPackage: _package,
  ); // tree
  static const service = IconData(
    0xf8a0,
    fontFamily: _font,
    fontPackage: _package,
  ); // wrench
  static const wash = IconData(
    0xf8d8,
    fontFamily: _font,
    fontPackage: _package,
  ); // drop
  static const tow = IconData(
    0xf2c1,
    fontFamily: _font,
    fontPackage: _package,
  ); // car (no truck in the set)
  static const chat = IconData(
    0xf3fb,
    fontFamily: _font,
    fontPackage: _package,
  ); // one chat bubble
  static const headset = IconData(
    0xf6bb,
    fontFamily: _font,
    fontPackage: _package,
  ); // headphones
  static const money = IconData(
    0xf616,
    fontFamily: _font,
    fontPackage: _package,
  ); // card

  // --- Rewards ------------------------------------------------------------
  static const badge = IconData(
    0xf7c4,
    fontFamily: _font,
    fontPackage: _package,
  ); // rosette
  static const badgeFill = IconData(
    0xf7c4,
    fontFamily: _font,
    fontPackage: _package,
  ); // same glyph (there is no filled rosette)
  static const streak = IconData(
    0xf672,
    fontFamily: _font,
    fontPackage: _package,
  ); // flame
  static const streakFill = IconData(
    0xf673,
    fontFamily: _font,
    fontPackage: _package,
  ); // flame, filled
  static const lock = IconData(
    0xf4c9,
    fontFamily: _font,
    fontPackage: _package,
  ); // lock, filled
  static const share = IconData(
    0xf4ca,
    fontFamily: _font,
    fontPackage: _package,
  ); // square with arrow up

  // --- Profile & system ---------------------------------------------------
  static const bell = IconData(
    0xf3e1,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const globe = IconData(
    0xf68d,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const shield = IconData(
    0xf7cf,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const phone = IconData(
    0xf4b9,
    fontFamily: _font,
    fontPackage: _package,
  ); // phone, filled
  static const appearance = IconData(
    0xf72e,
    fontFamily: _font,
    fontPackage: _package,
  ); // paintbrush
  static const signOut = IconData(
    0xf90e,
    fontFamily: _font,
    fontPackage: _package,
  ); // arrow leaving a square
  static const warning = IconData(
    0xf661,
    fontFamily: _font,
    fontPackage: _package,
  ); // exclamation triangle, filled
}
