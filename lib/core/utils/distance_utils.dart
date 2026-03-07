import 'package:geolocator/geolocator.dart';

/// Maximum distance in meters within which a worker is considered "at" the job site.
const double jobCheckInRadiusMeters = 100.0;

/// Calculates the distance in meters between two points using the Haversine formula
/// via [Geolocator.distanceBetween].
double calculateDistance(
  double lat1,
  double lon1,
  double lat2,
  double lon2,
) {
  return Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
}

/// Returns true if [distanceMeters] is within the allowed check-in radius.
bool isWithinCheckInRange(double distanceMeters) {
  return distanceMeters <= jobCheckInRadiusMeters;
}
