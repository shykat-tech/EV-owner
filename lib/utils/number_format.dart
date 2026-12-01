// Number helpers, so we don't need a formatting package yet.

/// 2350 → "2,350"   ·   186.5 (decimals: 1) → "186.5"
String formatNumber(num value, {int decimals = 0}) {
  final fixed = value.toStringAsFixed(decimals);
  final parts = fixed.split('.');
  // Put a comma before every group of 3 digits, counting from the right.
  final whole = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => ',',
  );
  return parts.length == 2 ? '$whole.${parts[1]}' : whole;
}

/// 2350 → "৳2,350" (Bangladeshi taka).
String formatTaka(num value) => '৳${formatNumber(value)}';

/// 186.456 → "186.5 kWh"
String formatKwh(num value) => '${formatNumber(value, decimals: 1)} kWh';
