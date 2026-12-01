import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Everything the app needs from the phone's GPS, in one class.
///
/// Screens and providers never call `Geolocator` directly, they go through
/// this. Tests plug in a fake (`FakeLocationService`) that sends made-up
/// positions, because tests have no GPS.
class LocationService {
  /// true if location is on and we may use it. Asks for permission
  /// ("Allow EV Club to access this device's location?") if needed.
  Future<bool> ensurePermission() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return false;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      return permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
    } catch (_) {
      return false;
    }
  }

  /// Where the phone is now, or null if we can't tell.
  Future<LatLng?> current() async {
    try {
      if (!await ensurePermission()) return null;
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium, // good enough for "2.3 km away"
          timeLimit: Duration(seconds: 10),
        ),
      );
      return LatLng(position.latitude, position.longitude);
    } catch (_) {
      return null; // location off, no fix in time, …
    }
  }

  /// A new position every time the phone moves ~10 m (for live trips).
  ///
  /// A Stream: many values over time (like an RxJS Observable or an
  /// event emitter). Listen to it, and cancel when done.
  Stream<LatLng> track() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // metres; ignores tiny GPS jitter
      ),
    ).map((position) => LatLng(position.latitude, position.longitude));
  }
}

final locationServiceProvider = Provider<LocationService>(
  (ref) => LocationService(),
);

/// The phone's current location, or null if we can't get it.
///
/// A FutureProvider: for values that take time to arrive. Widgets get an
/// `AsyncValue` that is "loading", "data" or "error" (like React Query's
/// isLoading / data / error).
final currentLocationProvider = FutureProvider<LatLng?>(
  (ref) => ref.watch(locationServiceProvider).current(),
);

/// Straight-line distance in km between two points.
///
/// `roundResult: false` matters: by default latlong2 rounds to whole
/// units, so 1.11 km became 1.0, and a 10 m GPS step became 0 km.
double distanceKm(LatLng from, LatLng to) =>
    const Distance(roundResult: false).as(LengthUnit.Kilometer, from, to);
