import 'package:geolocator/geolocator.dart';

/// Wraps geolocation for traceability. Requests permission lazily and returns
/// null on failure rather than throwing, so the emergency flow never aborts
/// just because a fix isn't available — a packet with no location is still
/// better than no packet.
class LocationService {
  LocationService._();
  static final LocationService instance = LocationService._();

  Future<bool> ensurePermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  Future<Position?> getCurrentLocation(
      {LocationAccuracy accuracy = LocationAccuracy.high}) async {
    try {
      if (!await ensurePermission()) return null;
      return await Geolocator.getCurrentPosition(desiredAccuracy: accuracy)
          .timeout(const Duration(seconds: 12));
    } catch (_) {
      // Fall back to the last known position if a fresh fix times out.
      try {
        return await Geolocator.getLastKnownPosition();
      } catch (_) {
        return null;
      }
    }
  }
}
