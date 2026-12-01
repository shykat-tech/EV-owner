import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// The phone's current location, or null if we can't get it
/// (location off, permission denied, or no GPS fix in time).
///
/// A FutureProvider: for values that take time to arrive. Widgets get an
/// `AsyncValue` that is "loading", "data" or "error" (like React Query's
/// isLoading / data / error).
final currentLocationProvider = FutureProvider<LatLng?>((ref) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return null;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      // Shows Android's "Allow EV Club to access this device's location?"
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium, // good enough for "2.3 km away"
        timeLimit: Duration(seconds: 10),
      ),
    );
    return LatLng(position.latitude, position.longitude);
  } catch (_) {
    // Any problem (incl. tests, where there's no GPS): just no location.
    return null;
  }
});

/// Straight-line distance in km between two points.
double distanceKm(LatLng from, LatLng to) =>
    const Distance().as(LengthUnit.Kilometer, from, to);
