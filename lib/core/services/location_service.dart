import 'package:geolocator/geolocator.dart';

/// Result of getting the current location. Either success with coordinates or an error message.
sealed class LocationResult {
  const LocationResult();
}

class LocationSuccess extends LocationResult {
  const LocationSuccess({required this.latitude, required this.longitude});
  final double latitude;
  final double longitude;
}

class LocationFailure extends LocationResult {
  const LocationFailure(this.message);
  final String message;
}

/// Service for device location using the geolocator package.
class LocationService {
  /// Requests location permission. Returns true if permission granted or already granted.
  Future<bool> requestPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  /// Returns whether location services are enabled on the device.
  Future<bool> isLocationServiceEnabled() async {
    return Geolocator.isLocationServiceEnabled();
  }

  /// Gets current position. Returns [LocationSuccess] with lat/lon or [LocationFailure] with a user-friendly message.
  Future<LocationResult> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return const LocationFailure(
        'Location services are disabled. Please enable them in your device settings.',
      );
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      return const LocationFailure(
        'Location permission was denied. Please allow location access to check in at job sites.',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      return const LocationFailure(
        'Location permission is permanently denied. Please enable it in your device settings.',
      );
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      return LocationSuccess(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (e) {
      return LocationFailure(
        'Could not get your location. Please ensure GPS is on and try again.',
      );
    }
  }
}
