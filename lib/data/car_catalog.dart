import 'package:material_ui/material_ui.dart';

/// One colour option for a model.
class CarColourOption {
  const CarColourOption(this.name, this.colour);

  final String name;
  final Color colour;
}

/// One model of a brand, with its colour options.
class CarModelInfo {
  const CarModelInfo({
    required this.name,
    required this.bodyType,
    required this.colours,
    this.imagePath,
  });

  final String name;
  final String bodyType;
  final List<CarColourOption> colours;
  final String? imagePath;
}

/// A car brand. [isEnabled] will later be set from the admin panel (Phase 9).
class CarBrand {
  const CarBrand({
    required this.name,
    required this.models,
    this.isEnabled = true,
  });

  final String name;
  final List<CarModelInfo> models;
  final bool isEnabled;
}

/// The brands, models and colours owners can pick in onboarding.
/// Fake data until the backend (Phase 8) and admin panel (Phase 9).
/// Only the BYD Seal has an image so far; the others show an icon.
class CarCatalog {
  CarCatalog._();

  static const List<CarBrand> brands = [
    CarBrand(
      name: 'BYD',
      models: [
        CarModelInfo(
          name: 'Seal',
          bodyType: 'Electric sedan',
          imagePath: 'assets/cars/byd_seal.webp',
          colours: [
            CarColourOption('Arctic Blue', Color(0xFF4E6A8C)),
            CarColourOption('Aurora White', Color(0xFFE8E8E6)),
            CarColourOption('Atlantis Grey', Color(0xFF6B7178)),
            CarColourOption('Cosmos Black', Color(0xFF141518)),
          ],
        ),
        CarModelInfo(
          name: 'Atto 3',
          bodyType: 'Electric SUV',
          colours: [
            CarColourOption('Surf Blue', Color(0xFF3F6E9A)),
            CarColourOption('Parkour Red', Color(0xFFB3262E)),
            CarColourOption('Boulder Grey', Color(0xFF7A7D80)),
            CarColourOption('Ski White', Color(0xFFEDEDEB)),
          ],
        ),
        CarModelInfo(
          name: 'Dolphin',
          bodyType: 'Electric hatchback',
          colours: [
            CarColourOption('Coral Pink', Color(0xFFE09C98)),
            CarColourOption('Urban Grey', Color(0xFF5F6368)),
            CarColourOption('Ski White', Color(0xFFEDEDEB)),
          ],
        ),
      ],
    ),
    CarBrand(
      name: 'MG',
      models: [
        CarModelInfo(
          name: 'MG4',
          bodyType: 'Electric hatchback',
          colours: [
            CarColourOption('Volcano Orange', Color(0xFFE0662B)),
            CarColourOption('Holborn Blue', Color(0xFF2B4C7E)),
            CarColourOption('Dover White', Color(0xFFEFEFEC)),
          ],
        ),
        CarModelInfo(
          name: 'ZS EV',
          bodyType: 'Electric SUV',
          colours: [
            CarColourOption('Battersea Blue', Color(0xFF2C5F8D)),
            CarColourOption('Diamond Red', Color(0xFF9E1B24)),
            CarColourOption('Arctic White', Color(0xFFF0F0EE)),
          ],
        ),
      ],
    ),
    CarBrand(
      name: 'Deepal',
      models: [
        CarModelInfo(
          name: 'S07',
          bodyType: 'Electric SUV',
          colours: [
            CarColourOption('Lunar Grey', Color(0xFF8A8D91)),
            CarColourOption('Lavender', Color(0xFF7A6A9A)),
            CarColourOption('Polar White', Color(0xFFEEEEEC)),
          ],
        ),
        CarModelInfo(
          name: 'L07',
          bodyType: 'Electric sedan',
          colours: [
            CarColourOption('Mist Blue', Color(0xFF7C93AE)),
            CarColourOption('Starry Black', Color(0xFF16171A)),
            CarColourOption('Polar White', Color(0xFFEEEEEC)),
          ],
        ),
      ],
    ),
    CarBrand(
      name: 'Audi',
      models: [
        CarModelInfo(
          name: 'Q8 e-tron',
          bodyType: 'Electric SUV',
          colours: [
            CarColourOption('Navarra Blue', Color(0xFF1F3A68)),
            CarColourOption('Daytona Grey', Color(0xFF4A4D52)),
            CarColourOption('Glacier White', Color(0xFFF0F0EE)),
          ],
        ),
        CarModelInfo(
          name: 'e-tron GT',
          bodyType: 'Electric sedan',
          colours: [
            CarColourOption('Tactical Green', Color(0xFF4E5A3C)),
            CarColourOption('Kemora Grey', Color(0xFF7D8082)),
            CarColourOption('Mythos Black', Color(0xFF101113)),
          ],
        ),
      ],
    ),
    CarBrand(
      name: 'BMW',
      models: [
        CarModelInfo(
          name: 'i4',
          bodyType: 'Electric sedan',
          colours: [
            CarColourOption('Portimao Blue', Color(0xFF1E4D8C)),
            CarColourOption('Sapphire Black', Color(0xFF15171B)),
            CarColourOption('Mineral White', Color(0xFFE9E9E4)),
          ],
        ),
        CarModelInfo(
          name: 'iX',
          bodyType: 'Electric SUV',
          colours: [
            CarColourOption('Phytonic Blue', Color(0xFF3B5F82)),
            CarColourOption('Aventurine Red', Color(0xFF6E1E2A)),
            CarColourOption('Storm Bay', Color(0xFF5A6066)),
          ],
        ),
      ],
    ),
  ];

  /// Brands owners can pick (the admin panel can switch brands off later).
  static List<CarBrand> get enabledBrands =>
      brands.where((brand) => brand.isEnabled).toList();

  /// Finds a brand by name, or null if there is none.
  static CarBrand? brandNamed(String name) {
    for (final brand in brands) {
      if (brand.name == name) return brand;
    }
    return null;
  }
}
