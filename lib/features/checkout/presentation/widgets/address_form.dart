import 'package:material_ui/material_ui.dart';
import 'package:matjary/core/l10n/l10n.dart';
import 'package:matjary/core/theme/app_colors.dart';
import 'package:matjary/core/theme/app_spacing.dart';
import 'package:matjary/core/utils/price_formatter.dart';
import 'package:matjary/features/checkout/domain/entities/checkout.dart';
import 'package:matjary/features/checkout/domain/services/current_location_service.dart';
import 'package:matjary/features/checkout/presentation/checkout_validators.dart';
import 'package:matjary/features/checkout/presentation/widgets/address_map_picker.dart';

/// The delivery-address form, shared by checkout (adding a new
/// address) and the profile address book (add/edit): recipient,
/// Egyptian phone, governorate with its shipping fee, city,
/// street, optional building/floor/apartment, the OpenStreetMap
/// pin, and delivery notes.
///
/// The parent owns saving: it calls [AddressFormState.validate]
/// and [AddressFormState.buildAddress] through a
/// `GlobalKey<AddressFormState>`, and checks
/// [AddressFormState.pinDropped] before accepting the address —
/// an untouched map centered on Cairo is not a dropped pin.
class AddressForm extends StatefulWidget {
  const new({
    required this.rates,
    required this.mapPickerBuilder,
    required this.locationService,
    this.initialAddress,
    this.initialName = '',
    this.initialPhone = '',
    this.initialGovernorateCode,
    this.showDefaultToggle = false,
    this.enabled = true,
    this.onGovernorateChanged,
    this.onPinMoved,
    this.onDirtyChanged,
    super.key,
  });

  /// The active governorate rates for the picker.
  final List<ShippingRate> rates;

  /// The map behind the pin picker; faked in tests.
  final AddressMapPickerBuilder mapPickerBuilder;

  /// Behind the map's my-location button; faked in tests.
  final CurrentLocationService locationService;

  /// The saved address being edited, if any. Its fields and pin
  /// pre-fill the form.
  final DeliveryAddress? initialAddress;

  /// Recipient pre-fill for a new address: the profile is the
  /// source of truth for name and phone, so checkout passes the
  /// account's values here.
  final String initialName;
  final String initialPhone;

  /// The governorate a new address starts on (the checkout's
  /// current pick, so the shipping fee does not jump).
  final String? initialGovernorateCode;

  /// Whether the "make this my default" switch shows. Hidden
  /// when editing the address that already is the default.
  final bool showDefaultToggle;

  final bool enabled;

  /// Fires when the picked governorate changes, so checkout can
  /// follow the shipping fee while the form is open.
  final ValueChanged<String>? onGovernorateChanged;

  /// Fires when the pin moves, so checkout can mirror it.
  final ValueChanged<MapPin>? onPinMoved;

  /// Fires when the form starts or stops differing from its
  /// initial values, so the page can guard leaving with
  /// unsaved edits. Editing a field back to its initial
  /// value makes the form clean again.
  final ValueChanged<bool>? onDirtyChanged;

  @override
  State<AddressForm> createState() => AddressFormState();
}

class AddressFormState extends State<AddressForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _labelController;
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _cityController;
  late final TextEditingController _streetController;
  late final TextEditingController _buildingController;
  late final TextEditingController _floorController;
  late final TextEditingController _apartmentController;
  late final TextEditingController _notesController;

  String? _governorateCode;
  double? _latitude;
  double? _longitude;
  bool _pinDropped = false;
  bool _makeDefault = false;

  /// The values the form started with, in field order, for
  /// the dirty check: a field edited back to its initial
  /// value is not a change.
  late final List<String> _initialTexts;
  late final String? _initialGovernorateCode;
  late final double? _initialLatitude;
  late final double? _initialLongitude;
  late final bool _initialMakeDefault;
  bool _lastDirty = false;

  List<TextEditingController> get _controllers => [
    _labelController,
    _nameController,
    _phoneController,
    _cityController,
    _streetController,
    _buildingController,
    _floorController,
    _apartmentController,
    _notesController,
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.initialAddress;
    _labelController = TextEditingController(text: initial?.label ?? '');
    _nameController = TextEditingController(
      text: initial?.recipientName ?? widget.initialName,
    );
    _phoneController = TextEditingController(
      text: initial?.phone ?? widget.initialPhone,
    );
    _cityController = TextEditingController(text: initial?.city ?? '');
    _streetController = TextEditingController(text: initial?.street ?? '');
    _buildingController = TextEditingController(text: initial?.building ?? '');
    _floorController = TextEditingController(text: initial?.floor ?? '');
    _apartmentController = TextEditingController(
      text: initial?.apartment ?? '',
    );
    _notesController = TextEditingController(text: initial?.notes ?? '');
    _governorateCode =
        initial?.governorateCode ?? widget.initialGovernorateCode;
    _latitude = initial?.latitude;
    _longitude = initial?.longitude;
    _pinDropped = initial?.hasPin ?? false;
    _makeDefault = initial?.isDefault ?? false;
    _initialTexts = [for (final c in _controllers) c.text];
    _initialGovernorateCode = _governorateCode;
    _initialLatitude = _latitude;
    _initialLongitude = _longitude;
    _initialMakeDefault = _makeDefault;
    for (final controller in _controllers) {
      controller.addListener(_notifyDirty);
    }
  }

  /// Whether anything differs from the initial values: any
  /// text field, the governorate, the default switch, or
  /// the pin position (dropping a first pin counts).
  bool get isDirty {
    for (var i = 0; i < _controllers.length; i++) {
      if (_controllers[i].text != _initialTexts[i]) return true;
    }
    return _governorateCode != _initialGovernorateCode ||
        _makeDefault != _initialMakeDefault ||
        _latitude != _initialLatitude ||
        _longitude != _initialLongitude;
  }

  void _notifyDirty() {
    final dirty = isDirty;
    if (dirty == _lastDirty) return;
    _lastDirty = dirty;
    widget.onDirtyChanged?.call(dirty);
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.removeListener(_notifyDirty);
    }
    _labelController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _streetController.dispose();
    _buildingController.dispose();
    _floorController.dispose();
    _apartmentController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  /// Whether the customer actually dropped the pin (or the
  /// edited address already had one).
  bool get pinDropped => _pinDropped;

  String? get governorateCode => _governorateCode;

  bool validate() => _formKey.currentState?.validate() ?? false;

  /// The address as entered. [id] is the saved row being
  /// edited, or null for a new address — a new address is
  /// always its own row, never an overwrite of the default.
  DeliveryAddress buildAddress({String? id}) {
    return DeliveryAddress(
      id: id,
      label: _labelController.text,
      isDefault: _makeDefault,
      recipientName: _nameController.text,
      phone: _phoneController.text,
      governorateCode: _governorateCode ?? '',
      city: _cityController.text,
      street: _streetController.text,
      building: _buildingController.text,
      floor: _floorController.text,
      apartment: _apartmentController.text,
      notes: _notesController.text,
      latitude: _latitude,
      longitude: _longitude,
    );
  }

  ShippingRate? get _selectedRate {
    for (final rate in widget.rates) {
      if (rate.governorateCode == _governorateCode) return rate;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final rate = _selectedRate;
    final initial = widget.initialAddress;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _labelController,
            enabled: widget.enabled,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l10n.addressLabel,
              hintText: l10n.addressLabelHint,
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextFormField(
            controller: _nameController,
            enabled: widget.enabled,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            decoration: InputDecoration(
              labelText: l10n.checkoutRecipientName,
              hintText: l10n.fullNameHint,
            ),
            validator: (value) => CheckoutValidators.recipientName(l10n, value),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextFormField(
            controller: _phoneController,
            enabled: widget.enabled,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.telephoneNumber],
            decoration: InputDecoration(
              labelText: l10n.checkoutPhone,
              hintText: l10n.phoneHint,
            ),
            validator: (value) => CheckoutValidators.phone(l10n, value),
          ),
          const SizedBox(height: AppSpacing.s12),
          DropdownButtonFormField<String>(
            initialValue: _governorateCode,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.checkoutGovernorate),
            items: [
              for (final option in widget.rates)
                DropdownMenuItem(
                  value: option.governorateCode,
                  child: Text(
                    '${option.nameFor(isArabic: isArabic)} · '
                    '${formatEgpPrice(option.fee, l10n)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: widget.enabled
                ? (value) {
                    if (value == null) return;
                    setState(() => _governorateCode = value);
                    _notifyDirty();
                    widget.onGovernorateChanged?.call(value);
                  }
                : null,
            validator: (value) => CheckoutValidators.governorate(l10n, value),
          ),
          if (rate != null) ...[
            const SizedBox(height: AppSpacing.s8),
            Text(
              l10n.checkoutDeliveryDays(
                rate.minDeliveryDays,
                rate.maxDeliveryDays,
              ),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: context.colors.textSecondary),
            ),
          ],
          const SizedBox(height: AppSpacing.s12),
          TextFormField(
            controller: _cityController,
            enabled: widget.enabled,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l10n.checkoutCity,
              hintText: l10n.checkoutCityHint,
            ),
            validator: (value) => CheckoutValidators.city(l10n, value),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextFormField(
            controller: _streetController,
            enabled: widget.enabled,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l10n.checkoutStreet,
              hintText: l10n.checkoutStreetHint,
            ),
            validator: (value) => CheckoutValidators.street(l10n, value),
          ),
          const SizedBox(height: AppSpacing.s12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _buildingController,
                  enabled: widget.enabled,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: l10n.checkoutBuilding),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: TextFormField(
                  controller: _floorController,
                  enabled: widget.enabled,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: l10n.checkoutFloor),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: TextFormField(
                  controller: _apartmentController,
                  enabled: widget.enabled,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.checkoutApartment,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
          Text(
            l10n.checkoutMapTitle,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            l10n.checkoutMapHint,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: context.colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.s12),
          widget.mapPickerBuilder(
            context,
            initialPin: initial?.hasPin ?? false
                ? MapPin(
                    latitude: initial!.latitude!,
                    longitude: initial.longitude!,
                  )
                : null,
            onPinMoved: (pin) {
              setState(() {
                _latitude = pin.latitude;
                _longitude = pin.longitude;
                _pinDropped = true;
              });
              _notifyDirty();
              widget.onPinMoved?.call(pin);
            },
            locationService: widget.locationService,
          ),
          if (_pinDropped && _latitude != null && _longitude != null) ...[
            const SizedBox(height: AppSpacing.s8),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                '${_latitude!.toStringAsFixed(5)}, '
                '${_longitude!.toStringAsFixed(5)}',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: context.colors.textSecondary),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.s12),
          TextFormField(
            controller: _notesController,
            enabled: widget.enabled,
            textInputAction: TextInputAction.done,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: l10n.checkoutNotes,
              hintText: l10n.checkoutNotesHint,
            ),
          ),
          if (widget.showDefaultToggle) ...[
            const SizedBox(height: AppSpacing.s8),
            SwitchListTile(
              contentPadding: EdgeInsetsDirectional.zero,
              title: Text(l10n.addressesMakeDefault),
              value: _makeDefault,
              onChanged: widget.enabled
                  ? (value) {
                      setState(() => _makeDefault = value);
                      _notifyDirty();
                    }
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}
