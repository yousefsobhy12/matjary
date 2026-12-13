import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:matjary/features/checkout/domain/services/current_location_service.dart';

/// [CurrentLocationService] on the geolocator plugin: service
/// check, permission check/request, then one high-accuracy fix
/// with a timeout so a weak GPS signal cannot hang the button.
class GeolocatorCurrentLocationService implements CurrentLocationService {
  const new();

  @override
  Future<CurrentLocationResult> currentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const CurrentLocationError(
          CurrentLocationFailure.serviceDisabled,
        );
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      switch (permission) {
        case LocationPermission.denied:
        case LocationPermission.unableToDetermine:
          return const CurrentLocationError(
            CurrentLocationFailure.permissionDenied,
          );
        case LocationPermission.deniedForever:
          return const CurrentLocationError(
            CurrentLocationFailure.permissionDeniedForever,
          );
        case LocationPermission.whileInUse:
        case LocationPermission.always:
          break;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return CurrentLocationSuccess(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } on LocationServiceDisabledException {
      return const CurrentLocationError(CurrentLocationFailure.serviceDisabled);
    } on PermissionDeniedException {
      return const CurrentLocationError(
        CurrentLocationFailure.permissionDenied,
      );
    } on TimeoutException {
      return const CurrentLocationError(CurrentLocationFailure.unavailable);
    } on Object {
      return const CurrentLocationError(CurrentLocationFailure.unavailable);
    }
  }

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
