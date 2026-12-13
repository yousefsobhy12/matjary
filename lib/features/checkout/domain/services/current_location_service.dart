/// Why getting the device's current location did not work, in
/// the app's own terms. The map turns each into a localized
/// message; manual pin placement stays available either way.
enum CurrentLocationFailure {
  /// Location services (GPS) are switched off on the device.
  serviceDisabled,

  /// The customer denied the permission this time; asking again
  /// on the next tap is allowed.
  permissionDenied,

  /// The permission is permanently denied; only the system
  /// app settings can grant it now.
  permissionDeniedForever,

  /// A timeout or any other platform error.
  unavailable,
}

/// The outcome of asking for the current location: coordinates
/// or a typed failure, never a throw across this boundary.
sealed class CurrentLocationResult {
  const new();
}

class CurrentLocationSuccess extends CurrentLocationResult {
  const new({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

class CurrentLocationError extends CurrentLocationResult {
  const new(this.failure);

  final CurrentLocationFailure failure;
}

/// The device's current location, behind an interface so the
/// checkout map never sees a location package's types and
/// tests can stand a fake in for the real GPS/permission flow.
abstract interface class CurrentLocationService {
  /// Checks the service and permission (asking when needed)
  /// and returns the current coordinates.
  Future<CurrentLocationResult> currentLocation();

  /// Opens the system settings page for this app, where a
  /// permanently denied permission can be granted.
  Future<bool> openAppSettings();

  /// Opens the system location settings, where the device
  /// location service can be switched on.
  Future<bool> openLocationSettings();
}
