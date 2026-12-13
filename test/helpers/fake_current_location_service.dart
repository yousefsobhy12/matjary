import 'dart:async';

import 'package:matjary/features/checkout/domain/services/current_location_service.dart';

/// In-memory current location, so widget tests drive the
/// my-location button without GPS or a permission dialog.
/// Tests set the result (or a gate to hold the loading state)
/// they want to exercise.
class FakeCurrentLocationService implements CurrentLocationService {
  new({
    this.result = const CurrentLocationSuccess(
      latitude: 30.0511,
      longitude: 31.3656,
    ),
  });

  CurrentLocationResult result;

  /// When set, calls wait for it before answering.
  Future<void>? gate;

  int calls = 0;
  int openAppSettingsCalls = 0;
  int openLocationSettingsCalls = 0;

  @override
  Future<CurrentLocationResult> currentLocation() async {
    calls++;
    final gate = this.gate;
    if (gate != null) await gate;
    return result;
  }

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalls++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    openLocationSettingsCalls++;
    return true;
  }
}
