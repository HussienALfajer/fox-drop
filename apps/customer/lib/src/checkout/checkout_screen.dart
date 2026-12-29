import 'package:core_auth/core_auth.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:core_maps/core_maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../account/addresses.dart';
import '../auth.dart';
import '../content.dart';
import '../cart/cart.dart';
import '../device.dart';
import '../location/delivery_point.dart';
import '../location/pin.dart';
import '../location/position.dart';
import '../notifications/permission.dart';
import '../profile/profile.dart';
import '../router.dart';
import 'checkout.dart';
import 'codes.dart';
import 'place_order.dart';
import 'problems.dart';
import 'quote.dart';
import 'quote_widgets.dart';

/// Checkout (CU §10.3–10.7), top to bottom: the problems, the address, the
/// note, «سأدفع بـ», the code, the payment, the estimate, the money and
/// «تأكيد الطلب». Unstyled until the design.
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  Set<FormProblem> _problems = const {};

  /// Whether the address was preselected, or the customer chose it.
  bool _addressSettled = false;
  late final CheckoutOpening _opening;
  final _code = TextEditingController();

  @override
  void dispose() {
    _opening.clear();
    _code.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // CU §4.7: the quote asked on opening checkout says so. When the cart's
    // quote is still alive, none would be asked: ask it again.
    _opening = ref.read(checkoutOpeningProvider)..mark();
    final alive = ref.exists(quoteProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (alive) ref.invalidate(quoteProvider);
      // An earlier attempt's failure is not shown again, and an old cart
      // empties (CU §10.1).
      ref.read(placeOrderProvider.notifier).done();
      ref.read(cartProvider.notifier).current();
      _preselect();
    });
  }

  /// CU §10.3 item 1: the saved address the point came from, or one within
  /// 200 m, or else the point as an unsaved address. The first answer decides,
  /// unless the customer chose a point or typed an address before it came.
  void _preselect() {
    ref.listenManual(savedAddressesProvider, (previous, next) {
      final saved = next.value;
      if (_addressSettled || saved == null) return;
      _addressSettled = true;
      final point = ref.read(deliveryPointProvider);
      if (point is! PointChecked) return;
      final address = preselectedAddress(point, saved);
      if (address == null) return;
      _chooseSaved(address);
    }, fireImmediately: true);
  }

  void _chooseSaved(SavedAddress address) {
    final point = ref.read(deliveryPointProvider);
    if (point is PointChecked && point.addressId == address.id) return;
    ref
        .read(deliveryPointProvider.notifier)
        .useAddress(address.id, pinOf(address), name: nameOf(address));
  }

  void _useCurrentLocation() {
    _addressSettled = true;
    ref.read(deliveryPointProvider.notifier).useCurrentLocation();
  }

  /// CU §7.4: a position worse than 100 m is adjusted on the map, which
  /// opens at it.
  Future<void> _adjustPin(GeoPoint point) async {
    final chosen = await context.push<GeoPoint>(
      pinPath(MapCamera(point, streetZoom)),
    );
    if (chosen != null && mounted) {
      _addressSettled = true;
      await ref.read(deliveryPointProvider.notifier).usePin(chosen);
    }
  }

  Future<void> _confirm(Quote quote, Cart cart, PointChecked point) async {
    final session = ref.read(customerAuth.session).value;
    // CU §10.7 item 2: a guest signs in here and comes back, to confirm what
    // the account's own quote says. This screen waits under the sign-in.
    if (session is! SignedIn) {
      await context.push(signInFrom('/checkout'));
      return;
    }
    // «أكمل بياناتك» comes before the first order (CU §5.3): the server
    // refuses one without it.
    final bool completed;
    try {
      completed = (await ref.read(profileProvider.future))?.completed ?? false;
    } on Object {
      ref.invalidate(profileProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).statusError)),
        );
      }
      return;
    }
    if (!completed) {
      if (mounted) {
        context.go(
          Uri(
            path: '/complete-profile',
            queryParameters: {'from': '/checkout'},
          ).toString(),
        );
      }
      return;
    }
    final addressId = point.addressId;
    final form = ref.read(checkoutFormProvider);
    final problems = formProblems(form, unsaved: addressId == null);
    setState(() => _problems = problems);
    if (problems.isNotEmpty) return;
    final far = await farPinMetres(
      ref.read(positionSourceProvider),
      point.point,
    );
    if (far != null) {
      if (!mounted) return;
      final send = await showDialog<bool>(
        context: context,
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          return AlertDialog(
            title: Text(l10n.customerFarPinTitle),
            content: Text(
              l10n.customerFarPinBody(l10n.formatDistance(far.round())),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.customerChangeAddress),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.customerFarPinSend),
              ),
            ],
          );
        },
      );
      if (send != true) return;
    }
    // CU §10.7 item 4 (Q11): the first order asks for notifications; the
    // order goes whatever the answer.
    final ask = ref.read(notificationAskProvider);
    if (await ask.due()) {
      if (!mounted) return;
      final allow = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          return AlertDialog(
            content: Text(l10n.customerNotificationsAsk),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.customerNotificationsNotNow),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.customerNotificationsAllow),
              ),
            ],
          );
        },
      );
      await ask.answer(allow: allow ?? false);
      if (!mounted) return;
    }
    await ref
        .read(placeOrderProvider.notifier)
        .place(
          PlaceCommand(
            cart: cart,
            quoteVersion: quote.version,
            point: point.point,
            addressId: addressId,
            form: form,
            payIn: ref.read(payInProvider).value,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cart = ref.watch(cartProvider).value?.cart;
    final point = ref.watch(deliveryPointProvider);
    final quote = ref.watch(quoteProvider);
    final place = ref.watch(placeOrderProvider);
    final now = ref.watch(clockProvider)();
    final q = quote.value;
    final problems = q == null || cart == null
        ? const <ProblemView>[]
        : problemViews(l10n, q, cart, now);
    final sending = place is PlaceSending;
    return Scaffold(
      appBar: AppBar(title: Text(cart?.restaurantName ?? l10n.customerCart)),
      body: cart == null
          // The cart empties a moment before the order's screen comes.
          ? Center(
              child: Text(
                sending ? l10n.customerSending : l10n.customerCartEmpty,
              ),
            )
          : ListView(
              padding: const EdgeInsetsDirectional.all(16),
              children: [
                for (final problem in problems)
                  ProblemTile(
                    problem: problem,
                    onChangeAddress: _useCurrentLocation,
                    // By its path: after «أكمل بياناتك» no cart is under
                    // checkout to go back to.
                    onEditCart: () => context.go('/cart'),
                    enabled: !quote.isLoading,
                  ),
                if (place is PlaceFailed)
                  ListTile(
                    key: const Key('place-failure'),
                    title: Text(_failureText(l10n, place.failure)),
                  ),
                ..._address(l10n, point),
                const Divider(),
                ..._note(l10n),
                const Divider(),
                if (q != null) ..._payIn(l10n, q),
                ..._codeField(l10n, cart, enabled: !sending),
                if (q != null) ..._codes(l10n, q, cart, enabled: !sending),
                ListTile(title: Text(l10n.customerCashOnDelivery)),
                if (q != null) ..._money(l10n, q),
                // CU §10.4: a fixed-amount code larger than the items value,
                // before confirming.
                if (q?.promoCode?.fixedAmountAboveItems ?? false)
                  ListTile(
                    key: const Key('code-above-items'),
                    title: Text(l10n.customerCodeAboveItems),
                  ),
                if (quote.isLoading) const LinearProgressIndicator(),
                if (quote.hasError)
                  TextButton(
                    onPressed: () => ref.invalidate(quoteProvider),
                    child: Text(l10n.customerTryAgain),
                  ),
                FilledButton(
                  key: const Key('confirm-order'),
                  onPressed:
                      q == null ||
                          problems.isNotEmpty ||
                          sending ||
                          quote.isLoading ||
                          quote.hasError ||
                          point is! PointChecked
                      ? null
                      : () => _confirm(q, cart, point),
                  child: Text(
                    sending
                        ? l10n.customerSending
                        : q == null
                        ? l10n.customerConfirm
                        : l10n.customerConfirmFor(
                            l10n.formatMoney(q.money.total, q.currency),
                          ),
                  ),
                ),
              ],
            ),
    );
  }

  List<Widget> _address(AppLocalizations l10n, DeliveryPointState point) {
    final saved = ref.watch(savedAddressesProvider).value ?? const [];
    // The address is the point's: a saved one, or the point itself unsaved.
    final chosen = point is PointChecked ? point.addressId : null;
    final form = ref.watch(checkoutFormProvider);
    void edit(CheckoutForm Function(CheckoutForm form) change) {
      _addressSettled = true;
      ref.read(checkoutFormProvider.notifier).update(change);
    }

    String? error(FormProblem problem, String text) =>
        _problems.contains(problem) ? text : null;
    return [
      ListTile(title: Text(l10n.customerDeliveryAddress)),
      RadioGroup<String?>(
        groupValue: chosen,
        onChanged: (value) {
          if (value == null) return _useCurrentLocation();
          _chooseSaved(saved.firstWhere((a) => a.id == value));
        },
        child: Column(
          children: [
            for (final address in saved)
              RadioListTile<String?>(
                key: Key('address-${address.id}'),
                value: address.id,
                enabled: address.neighbourhood != null,
                title: Text(switch (address.label.name) {
                  'home' => l10n.customerLabelHome,
                  'work' => l10n.customerLabelWork,
                  _ => address.customLabel ?? l10n.customerLabelOther,
                }),
                subtitle: Text(
                  [
                    address.street,
                    address.neighbourhood ?? l10n.customerOutsideZoneNow,
                  ].join(' · '),
                ),
              ),
            RadioListTile<String?>(
              key: const Key('address-current'),
              value: null,
              title: Text(l10n.customerDeliverToCurrentLocation),
            ),
          ],
        ),
      ),
      if (point is PointLocating) const LinearProgressIndicator(),
      if (point is PointUnavailable)
        ListTile(
          title: Text(l10n.customerLocationFailed),
          trailing: TextButton(
            onPressed: _useCurrentLocation,
            child: Text(l10n.customerTryAgain),
          ),
        ),
      if (chosen == null && point is PointChecked) ...[
        if ((point.accuracyMetres ?? 0) > accurateMetres)
          ListTile(
            title: Text(
              l10n.customerLowAccuracy(
                l10n.formatDistance(point.accuracyMetres!.round()),
              ),
            ),
            trailing: TextButton(
              key: const Key('adjust-pin'),
              onPressed: () => _adjustPin(point.point),
              child: Text(l10n.customerAdjustPin),
            ),
          ),
        ListTile(
          title: Text(l10n.customerNeighbourhood),
          subtitle: Text(point.zoneName ?? ''),
        ),
        _field(
          'address-street',
          l10n.customerStreet,
          form.street,
          (v) => edit((f) => f.copyWith(street: v)),
          error(FormProblem.street, l10n.customerLengthBetween(3, 100)),
        ),
        _field(
          'address-floor',
          l10n.customerFloor,
          form.floor,
          (v) => edit((f) => f.copyWith(floor: v)),
          error(FormProblem.floor, l10n.customerLengthUpTo(100)),
        ),
        _field(
          'address-landmark',
          l10n.customerLandmark,
          form.landmark,
          (v) => edit((f) => f.copyWith(landmark: v)),
          error(FormProblem.landmark, l10n.customerLengthBetween(3, 100)),
          hint: l10n.customerLandmarkHint,
        ),
        _field(
          'address-phone',
          l10n.customerContactPhone,
          form.contactPhone,
          (v) => edit((f) => f.copyWith(contactPhone: v)),
          error(FormProblem.contactPhone, l10n.signInInvalidPhone),
          hint: l10n.customerContactPhoneHint,
          keyboard: TextInputType.phone,
        ),
        if (form.contactPhone.trim().isNotEmpty)
          _field(
            'address-recipient',
            l10n.customerRecipientName,
            form.recipientName,
            (v) => edit((f) => f.copyWith(recipientName: v)),
            error(FormProblem.recipientName, l10n.customerLengthBetween(2, 60)),
          ),
        _field(
          'address-directions',
          l10n.customerDirections,
          form.directions,
          (v) => edit((f) => f.copyWith(directions: v)),
          error(FormProblem.directions, l10n.customerLengthUpTo(200)),
          hint: l10n.customerDirectionsHint,
        ),
        ...[
          CheckboxListTile(
            key: const Key('address-save'),
            value: form.save,
            onChanged: (v) => edit((f) => f.copyWith(save: v ?? false)),
            title: Text(l10n.customerSaveAddress),
          ),
          if (form.save) ...[
            Wrap(
              children: [
                for (final label in AddressLabel.values)
                  ChoiceChip(
                    label: Text(switch (label) {
                      AddressLabel.home => l10n.customerLabelHome,
                      AddressLabel.work => l10n.customerLabelWork,
                      AddressLabel.other => l10n.customerLabelOther,
                    }),
                    selected: form.label == label,
                    onSelected: (_) => edit((f) => f.copyWith(label: label)),
                  ),
              ],
            ),
            if (form.label == AddressLabel.other)
              _field(
                'address-custom-label',
                l10n.customerCustomLabel,
                form.customLabel,
                (v) => edit((f) => f.copyWith(customLabel: v)),
                error(
                  FormProblem.customLabel,
                  l10n.customerLengthBetween(1, 30),
                ),
              ),
          ],
        ],
      ],
    ];
  }

  List<Widget> _note(AppLocalizations l10n) {
    final form = ref.watch(checkoutFormProvider);
    final controller = ref.read(checkoutFormProvider.notifier);
    return [
      // «الملاحظات الجاهزة» from Content (AP §9.13); none while not read.
      Wrap(
        children: [
          for (final preset
              in ref.watch(contentProvider).value?.orderNotes ??
                  const <String>[])
            ActionChip(
              label: Text(preset),
              onPressed: () => controller.addPreset(preset),
            ),
        ],
      ),
      _field(
        'order-note',
        l10n.customerOrderNote,
        form.note,
        (v) => controller.update((f) => f.copyWith(note: v)),
        _problems.contains(FormProblem.notePhone)
            ? l10n.customerNoPhoneInNote
            : _problems.contains(FormProblem.noteTooLong)
            ? l10n.customerNoteTooLong(maxOrderNote)
            : null,
      ),
    ];
  }

  List<Widget> _payIn(AppLocalizations l10n, Quote q) {
    final chosen = ref.watch(payInProvider).value;
    final currencies = {
      q.currency,
      for (final e in q.equivalents.nonNulls) e.currency,
    };
    final payIn = q.payIn;
    return [
      ListTile(title: Text(l10n.customerPayIn)),
      Wrap(
        children: [
          ChoiceChip(
            key: const Key('pay-in-none'),
            label: Text(l10n.customerPayInUnset),
            selected: chosen == null,
            onSelected: (_) => ref.read(payInProvider.notifier).choose(null),
          ),
          for (final currency in currencies)
            ChoiceChip(
              key: Key('pay-in-$currency'),
              label: Text(l10n.currencySymbol(currency)),
              selected: chosen == currency,
              onSelected: (_) =>
                  ref.read(payInProvider.notifier).choose(currency),
            ),
        ],
      ),
      if (chosen != null && payIn != null)
        ListTile(
          title: Text(
            l10n.customerPayAbout(
              l10n.formatMoney(payIn.amount, payIn.currency),
            ),
          ),
        ),
    ];
  }

  /// The code (CU §10.4): «أدخل الكود» with «تطبيق», or the applied code
  /// with «إزالة»; another code replaces it from the suggestion or
  /// «الأكواد المتاحة لك» (`_codes`). The quote checks it and shows a refusal
  /// as a problem.
  List<Widget> _codeField(
    AppLocalizations l10n,
    Cart cart, {
    required bool enabled,
  }) {
    final carts = ref.read(cartProvider.notifier);
    final code = cart.code;
    if (code != null) {
      return [
        ListTile(
          key: const Key('code-applied'),
          // The server's form of the code once the quote names it.
          title: Text(ref.watch(quoteProvider).value?.promoCode?.code ?? code),
          trailing: TextButton(
            key: const Key('code-remove'),
            onPressed: enabled ? () => carts.setCode(null) : null,
            child: Text(l10n.customerCodeRemove),
          ),
        ),
      ];
    }
    return [
      ValueListenableBuilder(
        valueListenable: _code,
        builder: (context, value, _) => ListTile(
          title: TextField(
            key: const Key('code-field'),
            controller: _code,
            enabled: enabled,
            maxLength: maxCodeLength,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(labelText: l10n.customerCodeEnter),
          ),
          trailing: TextButton(
            key: const Key('code-apply'),
            onPressed: !enabled || value.text.trim().isEmpty
                ? null
                : () async {
                    await carts.setCode(_code.text);
                    _code.clear();
                  },
            child: Text(l10n.customerCodeApply),
          ),
        ),
      ),
    ];
  }

  /// CU §10.4, Q19: the suggestion «لديك كود يوفر عليك {المبلغ}: {الكود}»
  /// and «الأكواد المتاحة لك», each code with its value, minimum, hours, expiry and
  /// what it saves on this cart, or what its minimum still lacks. Only the
  /// customer's «تطبيق» applies one (U11).
  List<Widget> _codes(
    AppLocalizations l10n,
    Quote q,
    Cart cart, {
    required bool enabled,
  }) {
    String money(String minor) => l10n.formatMoney(minor, q.currency);
    final applied = q.promoCode?.code ?? cart.code;
    return [
      if (q.suggestedCode case final suggested?)
        ListTile(
          key: const Key('code-suggestion'),
          title: Text(
            l10n.customerCodeSuggestion(
              money(suggested.discount),
              suggested.code,
            ),
          ),
          trailing: TextButton(
            key: const Key('code-suggestion-apply'),
            onPressed: enabled
                ? () => _applyCode(l10n, cart, suggested.code)
                : null,
            child: Text(l10n.customerCodeApply),
          ),
        ),
      if (q.availableCodes.isNotEmpty)
        ListTile(
          key: const Key('codes-available'),
          title: Text(l10n.customerCodesAvailable),
        ),
      for (final code in q.availableCodes)
        ListTile(
          key: Key('code-available-${code.code}'),
          title: Text(code.code),
          subtitle: Text(
            [
              codeValueText(
                l10n,
                kind: CodeKind.values.byName(code.kind.name),
                percentBp: code.percentBp,
                amount: code.amount,
                maxDiscount: code.maxDiscount,
                currency: q.currency,
              ),
              if (code.minOrder case final minimum?)
                l10n.customerCodeMinimum(money(minimum)),
              if (code.hours case final hours?)
                l10n.customerCodeHours(
                  l10n.formatMinuteOfDay(hours.startMinute),
                  l10n.formatMinuteOfDay(hours.endMinute),
                ),
              l10n.customerCodeExpires(l10n.formatDate(code.validTo)),
              if (code.discount case final discount?)
                l10n.customerCodeSaves(money(discount)),
              if (code.missing case final missing?)
                l10n.customerCodeBelowMinimum(money(missing)),
            ].join(' · '),
          ),
          trailing: code.discount == null || code.code == applied
              ? null
              : TextButton(
                  key: Key('code-apply-${code.code}'),
                  onPressed: enabled
                      ? () => _applyCode(l10n, cart, code.code)
                      : null,
                  child: Text(l10n.customerCodeApply),
                ),
        ),
    ];
  }

  /// One code per order (CU §10.4): another code replaces the applied one
  /// once the customer confirms.
  Future<void> _applyCode(AppLocalizations l10n, Cart cart, String code) async {
    final current = cart.code;
    if (current != null && replacesCode(current, code)) {
      final shown = ref.read(quoteProvider).value?.promoCode?.code ?? current;
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          key: const Key('code-replace-ask'),
          content: Text(l10n.customerCodeReplaceAsk(shown, code)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.customerCancel),
            ),
            FilledButton(
              key: const Key('code-replace'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.customerCodeReplace),
            ),
          ],
        ),
      );
      if (replace != true) return;
    }
    await ref.read(cartProvider.notifier).setCode(code);
  }

  List<Widget> _money(AppLocalizations l10n, Quote q) {
    String money(String minor) => l10n.formatMoney(minor, q.currency);
    final m = q.money;
    return [
      ListTile(
        title: Text(
          l10n.customerArrivesWithin(q.estimate.fromMin, q.estimate.toMin),
        ),
      ),
      Thresholds(quote: q),
      _moneyLine(l10n.customerItemsValue, money(m.itemsValue)),
      _moneyLine(
        l10n.customerDeliveryFee,
        m.deliveryFree ? l10n.customerFree : money(m.deliveryFee),
      ),
      // «الخصم» with the code (CU §10.3 item 7); the quote names it only
      // when it applies.
      if (q.promoCode case final code?)
        _moneyLine(l10n.customerDiscountWithCode(code.code), money(m.discount))
      else if (BigInt.parse(m.discount) != BigInt.zero)
        _moneyLine(l10n.customerDiscount, money(m.discount)),
      if (BigInt.parse(m.rounding) != BigInt.zero)
        _moneyLine(l10n.customerRounding, money(m.rounding)),
      _moneyLine(l10n.customerTotal, money(m.total)),
      if (q.equivalents.isNotEmpty)
        ListTile(
          key: const Key('equivalents'),
          title: Text(
            l10n.customerOrEquivalents(
              [
                for (final e in q.equivalents.nonNulls)
                  l10n.formatMoney(e.amount, e.currency),
              ].join(' · '),
            ),
          ),
        ),
    ];
  }

  Widget _moneyLine(String label, String value) =>
      ListTile(title: Text(label), trailing: Text(value));

  Widget _field(
    String key,
    String label,
    String value,
    ValueChanged<String> onChanged,
    String? error, {
    String? hint,
    TextInputType? keyboard,
  }) => TextFormField(
    key: Key(key),
    initialValue: value,
    keyboardType: keyboard,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: error,
    ),
    onChanged: onChanged,
  );

  String _failureText(AppLocalizations l10n, PlaceFailure failure) =>
      switch (failure) {
        PlaceFailure.quoteChanged => l10n.customerQuoteChanged,
        PlaceFailure.blocked => l10n.customerOrderBlocked,
        PlaceFailure.address => l10n.customerAddressOutside,
        PlaceFailure.saveAddress => l10n.customerSaveAddressFailed,
        PlaceFailure.invalid => l10n.customerOrderInvalid,
        PlaceFailure.expired => l10n.customerCartExpired,
        PlaceFailure.unknown => l10n.customerSendFailed,
      };
}
