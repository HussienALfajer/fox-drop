import 'package:core_api/core_api.dart';
import 'package:core_auth/core_auth.dart';
import 'package:core_ui/core_ui.dart' show FoxGlyph;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show ValueChanged;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api.dart';
import '../checkout/checkout.dart';
import '../location/delivery_point.dart';
import '../location/position.dart';

/// Up to this many saved addresses (CU §7.3, fixed); the server refuses
/// more with `409 address_limit`.
const maxAddresses = 10;

/// A saved address's pin.
GeoPoint pinOf(SavedAddress address) => GeoPoint(
  address.location.latitude.toDouble(),
  address.location.longitude.toDouble(),
);

/// What [address] is called, for the place that it is.
AddressName nameOf(SavedAddress address) =>
    (label: address.label.name, custom: address.customLabel);

/// The icon of a place by its name: one of their own, whatever it says, and a
/// name this version does not know have the pin, as a place without one.
FoxGlyph addressGlyph(AddressName? name) => switch (name?.label) {
  'home' => FoxGlyph.home,
  'work' => FoxGlyph.work,
  'family' => FoxGlyph.family,
  _ => FoxGlyph.pin,
};

/// An address that was just added.
typedef AddedAddress = ({String id, GeoPoint pin, AddressName name});

/// What the address that [form] saves will be called.
AddressName nameOfForm(CheckoutForm form) => (
  label: form.label.name,
  custom: form.label == AddressLabel.other ? form.customLabel.trim() : null,
);

/// The fields of [address] as the form edits them (CU §7.3, U5): its own
/// contact number as typed, empty for the account's.
CheckoutForm formOf(SavedAddress address) => CheckoutForm(
  street: address.street,
  floor: address.floor ?? '',
  landmark: address.landmark,
  contactPhone: address.contactPhone ?? '',
  recipientName: address.recipientName ?? '',
  directions: address.directions ?? '',
  save: true,
  label: switch (address.label) {
    CustomerAddressListDtoOutputAddressesInnerLabelEnum.work =>
      AddressLabel.work,
    CustomerAddressListDtoOutputAddressesInnerLabelEnum.family =>
      AddressLabel.family,
    CustomerAddressListDtoOutputAddressesInnerLabelEnum.other =>
      AddressLabel.other,
    _ => AddressLabel.home,
  },
  customLabel: address.customLabel ?? '',
);

/// What the form still lacks: the pin, then the fields of CU §7.3 (the
/// checks checkout makes for an address it saves).
({bool pin, Set<FormProblem> fields}) addressProblems(
  GeoPoint? pin,
  CheckoutForm form,
) => (
  pin: pin == null,
  fields: formProblems(form.copyWith(save: true), unsaved: true, note: ''),
);

/// The body of `POST /v1/customer/addresses`, from checkout's «احفظ هذا
/// العنوان» too.
CustomerNewAddressDto newAddressDto(GeoPoint pin, CheckoutForm form) =>
    CustomerNewAddressDto(
      (b) => b
        ..location.latitude = pin.latitude
        ..location.longitude = pin.longitude
        ..label = switch (form.label) {
          AddressLabel.home => CustomerNewAddressDtoLabelEnum.home,
          AddressLabel.work => CustomerNewAddressDtoLabelEnum.work,
          AddressLabel.family => CustomerNewAddressDtoLabelEnum.family,
          AddressLabel.other => CustomerNewAddressDtoLabelEnum.other,
        }
        ..customLabel = form.label == AddressLabel.other
            ? form.customLabel.trim()
            : null
        ..street = form.street.trim()
        ..floor = _optional(form.floor)
        ..landmark = form.landmark.trim()
        ..contactPhone = form.contactE164
        ..recipientName = form.contactE164 == null
            ? null
            : form.recipientName.trim()
        ..directions = _optional(form.directions)
        ..isDefault = false,
    );

CustomerAddressFieldsDto _fieldsDto(GeoPoint pin, CheckoutForm form) {
  final fields = newAddressDto(pin, form);
  return CustomerAddressFieldsDto(
    (b) => b
      ..location.replace(fields.location)
      ..label = CustomerAddressFieldsDtoLabelEnum.valueOf(fields.label.name)
      ..customLabel = fields.customLabel
      ..street = fields.street
      ..floor = fields.floor
      ..landmark = fields.landmark
      ..contactPhone = fields.contactPhone
      ..recipientName = fields.recipientName
      ..directions = fields.directions,
  );
}

String? _optional(String value) => value.trim().isEmpty ? null : value.trim();

/// How an address command ended.
enum AddressOutcome {
  done,

  /// The pin is outside every active zone (`409 outside_zones`).
  outsideZones,

  /// [maxAddresses] are saved already (`409 address_limit`).
  limit,

  /// The address is gone, deleted on another phone (`404`).
  gone,
  failed,
}

/// «عناويني»'s commands (CU §7.3) over the existing routes. Each success
/// reads the list again and keeps the delivery point in step: a deleted
/// address (here or, `404`, on another phone) stops naming the point, an
/// edited one moves it to its new pin.
///
/// A save's `Idempotency-Key` (CU §19 item 28) belongs to its body: a lost
/// answer keeps it, so the same address saved again after it is saved once;
/// an answer or a refusal ends it, and another body takes a new one.
class AddressBook {
  AddressBook(this._ref);

  final Ref _ref;
  String? _key;
  String? _keyFor;

  CustomerApi get _api => _ref.read(coreApiProvider).getCustomerApi();

  /// [onAdded] hears the new address's id.
  Future<AddressOutcome> add(
    GeoPoint pin,
    CheckoutForm form, {
    ValueChanged<String>? onAdded,
  }) => _run(() async {
    final id = await create(newAddressDto(pin, form));
    onAdded?.call(id);
    return id;
  });

  /// Saves [body] and answers the new address's id; throws as the API does.
  /// Checkout's «احفظ هذا العنوان» calls it too.
  Future<String> create(CustomerNewAddressDto body) async {
    final fingerprint = body.toString();
    if (_keyFor != fingerprint) {
      _key = uuidV4();
      _keyFor = fingerprint;
    }
    try {
      final response = await _api.customerProfileAddAddress(
        idempotencyKey: _key!,
        customerNewAddressDto: body,
      );
      _key = null;
      _keyFor = null;
      return response.data!.id;
    } on DioException catch (error) {
      if (error.response != null) {
        _key = null;
        _keyFor = null;
      }
      rethrow;
    }
  }

  Future<AddressOutcome> update(
    String id,
    GeoPoint pin,
    CheckoutForm form,
  ) async {
    final outcome = await _run(
      () => _api.customerProfileUpdateAddress(
        addressId: id,
        customerAddressFieldsDto: _fieldsDto(pin, form),
      ),
    );
    final point = _ref.read(deliveryPointProvider.notifier);
    if (outcome == AddressOutcome.done) {
      await point.followAddress(id, pin, nameOfForm(form));
    }
    // Deleted on another phone: the point stays, unsaved.
    if (outcome == AddressOutcome.gone) point.forgetAddress(id);
    return outcome;
  }

  Future<AddressOutcome> makeDefault(String id) =>
      _run(() => _api.customerProfileSetDefaultAddress(addressId: id));

  Future<AddressOutcome> delete(String id) async {
    final outcome = await _run(
      () => _api.customerProfileDeleteAddress(addressId: id),
    );
    // Gone already (deleted on another phone) ends the same way.
    if (outcome == AddressOutcome.done || outcome == AddressOutcome.gone) {
      _ref.read(deliveryPointProvider.notifier).forgetAddress(id);
    }
    return outcome;
  }

  Future<AddressOutcome> _run(Future<Object?> Function() call) async {
    try {
      await call();
      _ref.invalidate(savedAddressesProvider);
      return AddressOutcome.done;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 404) {
        _ref.invalidate(savedAddressesProvider);
        return AddressOutcome.gone;
      }
      return switch (AuthRefusal.of(error).error) {
        'outside_zones' => AddressOutcome.outsideZones,
        'address_limit' => AddressOutcome.limit,
        _ => AddressOutcome.failed,
      };
    }
  }
}

/// Kept for the app's life: it holds nothing, and a command outlives the
/// screen that started it.
final addressBookProvider = Provider<AddressBook>(AddressBook.new);

/// The zone at a pin chosen in the form, for «الحي» (CU §7.3: filled from
/// the zone, read-only): its name, or null outside every active zone. The
/// server checks it again when saving.
final pinZoneProvider = FutureProvider.autoDispose.family<String?, GeoPoint>((
  ref,
  pin,
) async {
  final answer = await ref
      .read(coreApiProvider)
      .getCustomerApi()
      .customerProfileLocation(
        latitude: '${pin.latitude}',
        longitude: '${pin.longitude}',
      );
  return answer.data!.zone?.name;
});
