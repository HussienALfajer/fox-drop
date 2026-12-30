import 'package:core_api/core_api.dart';
import 'package:core_auth/core_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api.dart';
import '../auth.dart';
import '../cart/item_choice.dart';
import '../content.dart';
import '../location/delivery_point.dart';
import '../location/position.dart';
import '../profile/profile.dart';
import 'pay_with.dart';

/// Whether [point] cannot be ordered to as it is: one from the phone that is
/// worse than [accurateMetres] is set on the map first (CU §7.4).
bool isLoose(DeliveryPointState point) =>
    point is PointChecked &&
    point.addressId == null &&
    (point.accuracyMetres ?? 0) > accurateMetres;

typedef SavedAddress = CustomerAddressListDtoOutputAddressesInner;

/// A saved address this close to the browsing point is preselected (CU §10.3
/// item 1, fixed).
const nearbyAddressMetres = 200.0;

/// The note to the restaurant and the captain is up to 200 characters (CU
/// §10.3 item 2, fixed).
const maxOrderNote = 200;

/// The signed-in customer's saved addresses (CU §7.3); none for a guest.
/// Checkout shows no list while the read fails, so it is read again.
final savedAddressesProvider = FutureProvider.autoDispose<List<SavedAddress>>(
  (ref) => ref.readAgainOnFailure(after: const Duration(seconds: 5), () async {
    final session = await ref.watch(customerAuth.session.future);
    if (session is! SignedIn) return const [];
    final response = await ref
        .watch(coreApiProvider)
        .getCustomerApi()
        .customerProfileAddresses();
    return response.data!.addresses.toList();
  }),
);

/// The saved address to preselect for [point] (CU §10.3 item 1): the one it
/// came from, or else one inside a zone within [nearbyAddressMetres].
SavedAddress? preselectedAddress(PointChecked point, List<SavedAddress> saved) {
  for (final address in saved) {
    if (address.id == point.addressId) return address;
  }
  SavedAddress? nearest;
  var nearestMetres = double.infinity;
  for (final address in saved) {
    if (address.neighbourhood == null) continue;
    final metres = point.point.metresTo(
      GeoPoint(
        address.location.latitude.toDouble(),
        address.location.longitude.toDouble(),
      ),
    );
    if (metres <= nearbyAddressMetres && metres < nearestMetres) {
      nearest = address;
      nearestMetres = metres;
    }
  }
  return nearest;
}

enum AddressLabel { home, work, family, other }

/// The fields of an unsaved address (CU §7.3, §7.4) and the order's note,
/// kept while the app runs so a guest who signs in at «تأكيد الطلب» comes
/// back to what they typed.
class CheckoutForm {
  const CheckoutForm({
    this.street = '',
    this.floor = '',
    this.landmark = '',
    this.contactPhone = '',
    this.contactCountry = 'SY',
    this.recipientName = '',
    this.directions = '',
    this.save = false,
    this.label = AddressLabel.home,
    this.customLabel = '',
    this.note = '',
    this.parts = const {},
    this.readyNotes = const {},
    this.have,
  });

  factory CheckoutForm.fromJson(Map<String, Object?> json) => CheckoutForm(
    street: json['street']! as String,
    floor: json['floor']! as String,
    landmark: json['landmark']! as String,
    contactPhone: json['contactPhone']! as String,
    contactCountry: json['contactCountry']! as String,
    recipientName: json['recipientName']! as String,
    directions: json['directions']! as String,
    save: json['save']! as bool,
    label: AddressLabel.values.byName(json['label']! as String),
    customLabel: json['customLabel']! as String,
    note: json['note']! as String,
    parts: {
      for (final part in json['parts']! as List)
        AddressPart.values.byName(part as String),
    },
    readyNotes: {...(json['readyNotes']! as List).cast<String>()},
    have: switch (json['have']) {
      {'currency': final String currency, 'amount': final String? amount} =>
        PayHave(currency, amount == null ? null : BigInt.parse(amount)),
      _ => null,
    },
  );

  Map<String, Object?> toJson() => {
    'street': street,
    'floor': floor,
    'landmark': landmark,
    'contactPhone': contactPhone,
    'contactCountry': contactCountry,
    'recipientName': recipientName,
    'directions': directions,
    'save': save,
    'label': label.name,
    'customLabel': customLabel,
    'note': note,
    'parts': [for (final part in parts) part.name],
    'readyNotes': [...readyNotes],
    'have': switch (have) {
      final have? => {
        'currency': have.currency,
        'amount': have.amount?.toString(),
      },
      null => null,
    },
  };

  final String street;
  final String floor;
  final String landmark;

  /// Empty is the account's own number (U5).
  final String contactPhone;

  /// Where [contactPhone] is from when it does not say: one of
  /// [contactCountries].
  final String contactCountry;
  final String recipientName;
  final String directions;

  /// «احفظ هذا العنوان», off by default (CU §7.4).
  final bool save;
  final AddressLabel label;
  final String customLabel;
  final String note;

  /// What was added to the two fields every address has.
  final Set<AddressPart> parts;

  /// The codes of the ready notes that are chosen (AP §9.13).
  final Set<String> readyNotes;

  /// «كم سيكون معك؟» (CU §10.5): of this order, so never remembered after it.
  final PayHave? have;

  /// Whether [other] writes the same address.
  bool sameAddress(CheckoutForm other) =>
      street == other.street &&
      floor == other.floor &&
      landmark == other.landmark &&
      contactPhone == other.contactPhone &&
      contactCountry == other.contactCountry &&
      recipientName == other.recipientName &&
      directions == other.directions &&
      save == other.save &&
      label == other.label &&
      customLabel == other.customLabel;

  CheckoutForm copyWith({
    String? street,
    String? floor,
    String? landmark,
    String? contactPhone,
    String? contactCountry,
    String? recipientName,
    String? directions,
    bool? save,
    AddressLabel? label,
    String? customLabel,
    String? note,
    Set<AddressPart>? parts,
    Set<String>? readyNotes,
    PayHave? Function()? have,
  }) => CheckoutForm(
    street: street ?? this.street,
    floor: floor ?? this.floor,
    landmark: landmark ?? this.landmark,
    contactPhone: contactPhone ?? this.contactPhone,
    contactCountry: contactCountry ?? this.contactCountry,
    recipientName: recipientName ?? this.recipientName,
    directions: directions ?? this.directions,
    save: save ?? this.save,
    label: label ?? this.label,
    customLabel: customLabel ?? this.customLabel,
    note: note ?? this.note,
    parts: parts ?? this.parts,
    readyNotes: readyNotes ?? this.readyNotes,
    have: have == null ? this.have : have(),
  );

  /// Whether another person receives the order. «عناويني» has no part to add:
  /// there a number says so.
  bool get otherReceives =>
      parts.contains(AddressPart.recipient) || _t(contactPhone).isNotEmpty;

  /// The contact number as E.164, null for the account's own and for one that
  /// is not a mobile of [contactCountries].
  String? get contactE164 {
    final value = _t(contactPhone);
    if (value.isEmpty) return null;
    final reading = foxReadPhone(value, contactCountry);
    return contactCountries.contains(reading.country) ? reading.e164 : null;
  }
}

/// Where a contact number may be from (CU §7.3).
const contactCountries = ['SY', 'TR'];

/// What an address can have beside its street and what it is near; each is
/// asked for with a button of its own.
enum AddressPart { floor, recipient, directions }

/// A field of the unsaved address or the note that cannot be sent.
/// In the order they stand on the page.
enum FormProblem {
  street,
  landmark,
  floor,
  recipientName,
  contactPhone,
  directions,
  customLabel,
  noteTooLong,
  notePhone,
}

String _t(String value) => value.trim();

bool _length(String value, int min, int max) {
  final length = _t(value).length;
  return length >= min && length <= max;
}

/// The checks of CU §7.3 and §10.3 item 2; the server checks them again.
/// [unsaved] is false when a saved address is chosen.
/// [note] is the whole of it ([orderNote]).
Set<FormProblem> formProblems(
  CheckoutForm form, {
  required bool unsaved,
  required String note,
}) => {
  if (unsaved) ...{
    if (!_length(form.street, 3, 100)) FormProblem.street,
    if (_t(form.floor).length > 100) FormProblem.floor,
    if (!_length(form.landmark, 3, 100)) FormProblem.landmark,
    if (form.otherReceives) ...{
      if (!validName(form.recipientName, most: 60)) FormProblem.recipientName,
      if (form.contactE164 == null) FormProblem.contactPhone,
    },
    if (_t(form.directions).length > 200) FormProblem.directions,
    if (form.save &&
        form.label == AddressLabel.other &&
        !_length(form.customLabel, 1, 30))
      FormProblem.customLabel,
  },
  if (note.length > maxOrderNote) FormProblem.noteTooLong,
  if (hasPhoneNumber(form.note)) FormProblem.notePhone,
};

/// Between two of the notes that are sent as one.
const _noteJoin = '، ';

/// The note as it is sent: the ready ones that are chosen, in the order of
/// [ready], then the written one (CU §10.3 item 2). One that is not in Content
/// any more is left out.
String orderNote(List<ReasonChoice> ready, CheckoutForm form) => [
  for (final note in ready)
    if (form.readyNotes.contains(note.code)) note.label,
  if (_t(form.note).isNotEmpty) _t(form.note),
].join(_noteJoin);

/// How long the written note may be beside the ready ones that are chosen.
int noteRoom(List<ReasonChoice> ready, CheckoutForm form) {
  final chosen = orderNote(ready, form.copyWith(note: ''));
  return chosen.isEmpty
      ? maxOrderNote
      : maxOrderNote - chosen.length - _noteJoin.length;
}

/// Each is the other's opposite (AP §9.13), whatever the owner words them.
const _opposites = {'send_cutlery': 'no_cutlery', 'no_cutlery': 'send_cutlery'};

class CheckoutFormController extends Notifier<CheckoutForm> {
  @override
  CheckoutForm build() {
    // What an account wrote (an address, a name, a number) leaves with it.
    // What a guest wrote stays for the account they sign in to.
    // Watched, so that no page reads the old one in between.
    final was = _account;
    _account = ref.watch(
      customerAuth.session.select(
        (session) => switch (session.value) {
          SignedIn(:final accountId) => accountId,
          _ => null,
        },
      ),
    );
    return was == null
        ? stateOrNull ?? const CheckoutForm()
        : const CheckoutForm();
  }

  String? _account;

  void update(CheckoutForm Function(CheckoutForm form) change) =>
      state = change(state);

  /// Chooses a ready note (CU §10.3 item 2), or lets it go.
  void toggleNote(String code) {
    final now = state.readyNotes;
    state = state.copyWith(
      readyNotes: now.contains(code)
          ? now.difference({code})
          : {
              ...now.difference({_opposites[code]}),
              code,
            },
    );
  }

  void addPart(AddressPart part) =>
      state = state.copyWith(parts: {...state.parts, part});

  /// The account's owner receives the order after all.
  void removeRecipient() => state = state.copyWith(
    parts: state.parts.difference({AddressPart.recipient}),
    recipientName: '',
    contactPhone: '',
    contactCountry: contactCountries.first,
  );

  void reset() => state = const CheckoutForm();
}

final checkoutFormProvider =
    NotifierProvider<CheckoutFormController, CheckoutForm>(
      CheckoutFormController.new,
    );
