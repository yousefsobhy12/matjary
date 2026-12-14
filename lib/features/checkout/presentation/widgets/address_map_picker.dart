import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_radius.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/widgets/app_snackbar.dart';
import 'package:matjary/features/checkout/domain/services/current_location_service.dart';

/// A point on the delivery map, in the app's own terms. The
/// checkout never sees a map package's coordinate type, so the
/// map behind the picker can change (OpenStreetMap today,
/// Google Maps for a client who pays for it) without touching
/// the form, the cubit or the saved address.
class MapPin {
  const new({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  /// Cairo, where the map opens before the customer drops the
  /// pin. It is a starting view, not a dropped pin.
  static const MapPin cairo = MapPin(latitude: 30.0444, longitude: 31.2357);
}

/// Builds the map the checkout shows. The page takes a builder
/// so tests can stand a fake map in for the real tiles, and a
/// future map provider swaps in behind the same signature.
typedef AddressMapPickerBuilder = Widget Function(
  BuildContext context, {
  required MapPin? initialPin,
  required ValueChanged<MapPin> onPinMoved,
  required CurrentLocationService locationService,
});

/// The OpenStreetMap pin picker: free tiles, no API key, with
/// the attribution OpenStreetMap requires.
///
/// Center-pin pattern: the pin stays in the middle and the
/// customer drags the map under it (or taps a spot to jump
/// there). It is the pattern delivery apps use because the
/// finger never covers the exact door being picked.
class OsmAddressMapPicker extends StatefulWidget {
  const new({
    required this.onPinMoved,
    required this.locationService,
    this.initialPin,
    super.key,
  });

  final MapPin? initialPin;

  /// Behind the my-location button; faked in tests.
  final CurrentLocationService locationService;

  /// Fires when the customer drags or taps the map — never for
  /// the opening view, so an untouched map is not a dropped pin.
  final ValueChanged<MapPin> onPinMoved;

  @override
  State<OsmAddressMapPicker> createState() => _OsmAddressMapPickerState();
}

class _OsmAddressMapPickerState extends State<OsmAddressMapPicker> {
  final MapController _controller = MapController();
  double _zoom = 13;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _zoomBy(double delta) {
    final camera = _controller.camera;
    _zoom = (camera.zoom + delta).clamp(5, 18);
    _controller.move(camera.center, _zoom);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final initial = widget.initialPin ?? MapPin.cairo;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: SizedBox(
        height: 240,
        child: Stack(
          children: [
            FlutterMap(
              mapController: _controller,
              options: MapOptions(
                initialCenter: LatLng(initial.latitude, initial.longitude),
                initialZoom: widget.initialPin == null ? 11 : 15,
                minZoom: 5,
                maxZoom: 18,
                backgroundColor: colors.surfaceMuted,
                onTap: (tapPosition, point) {
                  _controller.move(point, _controller.camera.zoom);
                  widget.onPinMoved(
                    MapPin(
                      latitude: point.latitude,
                      longitude: point.longitude,
                    ),
                  );
                },
                onPositionChanged: (camera, hasGesture) {
                  _zoom = camera.zoom;
                  if (!hasGesture) return;
                  widget.onPinMoved(
                    MapPin(
                      latitude: camera.center.latitude,
                      longitude: camera.center.longitude,
                    ),
                  );
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'app.matjary.matjary',
                ),
              ],
            ),
            // The attribution OpenStreetMap requires, always
            // visible over the tiles.
            PositionedDirectional(
              start: AppSpacing.s8,
              bottom: AppSpacing.s8,
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.s8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: colors.surface.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  l10n.checkoutMapAttribution,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: colors.textSecondary),
                ),
              ),
            ),
            // The center pin. Its tip sits on the map center:
            // the icon is lifted by half its height so the point
            // of the pin, not its middle, marks the door.
            const Center(
              child: Padding(
                padding: EdgeInsets.only(bottom: 36),
                child: Icon(
                  Icons.location_pin,
                  size: 40,
                  color: Color(0xFFD64541),
                  shadows: [
                    Shadow(
                      color: Colors.black38,
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
            PositionedDirectional(
              end: AppSpacing.s12,
              top: AppSpacing.s12,
              child: Column(
                children: [
                  _ZoomButton(
                    icon: Icons.add,
                    tooltip: l10n.checkoutMapZoomIn,
                    onPressed: () => _zoomBy(1),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  _ZoomButton(
                    icon: Icons.remove,
                    tooltip: l10n.checkoutMapZoomOut,
                    onPressed: () => _zoomBy(-1),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  MyLocationButton(
                    locationService: widget.locationService,
                    onLocated: (pin) {
                      _controller.move(LatLng(pin.latitude, pin.longitude), 16);
                      widget.onPinMoved(pin);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZoomButton extends StatelessWidget {
  const new({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      shape: const CircleBorder(),
      elevation: 2,
      child: IconButton(
        icon: Icon(icon, size: 20),
        tooltip: tooltip,
        onPressed: onPressed,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        padding: EdgeInsets.zero,
      ),
    );
  }
}

/// The default picker the checkout page builds.
Widget buildOsmAddressMapPicker(
  BuildContext context, {
  required MapPin? initialPin,
  required ValueChanged<MapPin> onPinMoved,
  required CurrentLocationService locationService,
}) {
  return OsmAddressMapPicker(
    initialPin: initialPin,
    onPinMoved: onPinMoved,
    locationService: locationService,
  );
}

/// The target button on the map: one tap asks for the device
/// location (permission included) and hands the pin back.
/// Every failure is a localized snackbar and the manual pin
/// stays the fallback, so there is no dead end; a permanently
/// denied permission or a switched-off service offers the
/// system settings that can fix it.
class MyLocationButton extends StatefulWidget {
  const new({
    required this.locationService,
    required this.onLocated,
    super.key,
  });

  final CurrentLocationService locationService;
  final ValueChanged<MapPin> onLocated;

  @override
  State<MyLocationButton> createState() => _MyLocationButtonState();
}

class _MyLocationButtonState extends State<MyLocationButton> {
  bool _locating = false;

  Future<void> _locate() async {
    if (_locating) return;
    setState(() => _locating = true);
    final result = await widget.locationService.currentLocation();
    if (!mounted) return;
    setState(() => _locating = false);
    final l10n = context.l10n;
    switch (result) {
      case CurrentLocationSuccess(:final latitude, :final longitude):
        widget.onLocated(MapPin(latitude: latitude, longitude: longitude));
      case CurrentLocationError(:final failure):
        final (message, action) = switch (failure) {
          CurrentLocationFailure.serviceDisabled => (
            l10n.checkoutLocationServiceOff,
            widget.locationService.openLocationSettings,
          ),
          CurrentLocationFailure.permissionDenied => (
            l10n.checkoutLocationPermissionDenied,
            null,
          ),
          CurrentLocationFailure.permissionDeniedForever => (
            l10n.checkoutLocationPermissionDeniedForever,
            widget.locationService.openAppSettings,
          ),
          CurrentLocationFailure.unavailable => (
            l10n.checkoutLocationUnavailable,
            null,
          ),
        };
        showAppSnackBar(
          context,
          message: message,
          kind: AppSnackBarKind.error,
          actionLabel: action == null
              ? null
              : l10n.checkoutLocationOpenSettings,
          onAction: action,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      shape: const CircleBorder(),
      elevation: 2,
      child: IconButton(
        icon: _locating
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.my_location, size: 20),
        tooltip: context.l10n.checkoutMapMyLocation,
        onPressed: _locating ? null : _locate,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        padding: EdgeInsets.zero,
      ),
    );
  }
}
