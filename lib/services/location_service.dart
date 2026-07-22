import 'package:geolocator/geolocator.dart';

enum LocationOutcome { ok, serviceDisabled, denied, deniedForever }

class LocationResult {
  final LocationOutcome outcome;
  final double? lat;
  final double? lng;
  const LocationResult(this.outcome, {this.lat, this.lng});
}

class LocationService {
  /// Requests permission as needed and returns the current position.
  Future<LocationResult> resolve() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return const LocationResult(LocationOutcome.serviceDisabled);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      return const LocationResult(LocationOutcome.denied);
    }
    if (permission == LocationPermission.deniedForever) {
      return const LocationResult(LocationOutcome.deniedForever);
    }

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    return LocationResult(LocationOutcome.ok, lat: pos.latitude, lng: pos.longitude);
  }
}
