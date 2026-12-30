import 'dart:async';

import 'package:core_auth/core_auth.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:core_maps/core_maps.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../account/addresses.dart';
import '../home/page_head.dart';
import '../home/parts.dart';
import '../home/place_panel.dart';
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
import 'address_card.dart';
import 'address_form.dart';
import 'checkout.dart';
import 'far_pin_sheet.dart';
import 'note_part.dart';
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
  /// What was refused and is not mended yet.
  Set<FormProblem> _wrong = const {};

  /// Where each part of the form is, so that the first wrong one can be shown.
  final _places = {
    for (final problem in FormProblem.values)
      problem: GlobalKey(debugLabel: problem.name),
  };
  final _panel = GlobalKey<PlacePanelOriginState>();

  /// Whether the page is scrolled under its head.
  final _left = ValueNotifier(false);

  /// Whether the address was preselected, or the customer chose it.
  bool _addressSettled = false;
  late final CheckoutOpening _opening;
  final _code = TextEditingController();

  @override
  void dispose() {
    _opening.clear();
    _code.dispose();
    _left.dispose();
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

  /// A place that could not be checked is asked about again, whichever it was;
  /// a position that was not found is looked for again.
  void _retry(DeliveryPointState point) {
    if (point case PointUnavailable(failure: null)) {
      unawaited(ref.read(deliveryPointProvider.notifier).retry());
    } else {
      _useCurrentLocation();
    }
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

  /// The whole note as it stands (CU §10.3 item 2).
  String get _note => orderNote(
    ref.read(contentProvider).value?.orderNotes ?? const [],
    ref.read(checkoutFormProvider),
  );

  Set<FormProblem> _check() {
    final point = ref.read(deliveryPointProvider);
    return formProblems(
      ref.read(checkoutFormProvider),
      unsaved: point is PointChecked && point.addressId == null,
      note: _note,
    );
  }

  /// Takes away what is mended.
  void _mend() {
    if (_wrong.isEmpty) return;
    final still = _wrong.intersection(_check());
    if (still.length != _wrong.length) setState(() => _wrong = still);
  }

  /// A phone number in the note is refused as soon as it is left (Q25).
  void _noteLeft() {
    if (!mounted || !_check().contains(FormProblem.notePhone)) return;
    setState(() => _wrong = {..._wrong, FormProblem.notePhone});
  }

  void _refuse(Set<FormProblem> problems) {
    setState(() => _wrong = problems);
    final first = FormProblem.values.firstWhere(problems.contains);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final place =
          _places[_noteProblems.contains(first)
                  ? FormProblem.notePhone
                  : first]!
              .currentContext;
      if (place == null) return;
      unawaited(
        Scrollable.ensureVisible(
          place,
          alignment: _errorAt,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : FoxMotion.swap,
          curve: FoxMotion.out,
        ),
      );
    });
  }

  static const _noteProblems = {FormProblem.noteTooLong, FormProblem.notePhone};

  /// How far down the page the first wrong field is brought.
  static const _errorAt = 0.15;

  Future<void> _confirm(Quote quote, Cart cart, PointChecked point) async {
    // What this phone can tell alone comes first (CU §7.4, §10.7).
    if (isLoose(point)) return _adjustPin(point.point);
    final problems = _check();
    if (problems.isNotEmpty) return _refuse(problems);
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
    final far = await farPin(ref.read(positionSourceProvider), point.point);
    if (far != null) {
      if (!mounted) return;
      final said = await askFarPin(
        context,
        pin: point.point,
        phone: far.phone,
        metres: far.metres,
      );
      if (said == FarPin.change) _panel.currentState?.open();
      if (said != FarPin.send) return;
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
            note: _note,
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
    final asked = quote.value;
    final q = asked?.quote;
    final problems = asked == null || cart == null
        ? const <ProblemView>[]
        : problemViews(l10n, asked, now);
    final sending = place is PlaceSending;
    ref.listen(checkoutFormProvider, (_, _) => _mend());
    final gap = SizedBox(height: shortPhone(context) ? _lowGap : FoxSpace.xl);
    // What is under the note is unstyled until its own design.
    return Scaffold(
      backgroundColor: Theme.of(context).extension<FoxColors>()!.canvas,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHead(title: l10n.customerCheckoutTitle, left: _left),
          Expanded(
            child: cart == null
                // The cart empties a moment before the order's screen comes.
                ? Center(
                    child: Text(
                      sending ? l10n.customerSending : l10n.customerCartEmpty,
                    ),
                  )
                : NotificationListener<ScrollNotification>(
                    onNotification: (scroll) {
                      if (scroll.depth == 0) {
                        _left.value = scroll.metrics.pixels > 0;
                      }
                      return false;
                    },
                    child: SingleChildScrollView(
                      key: const Key('checkout-page'),
                      padding: EdgeInsets.only(
                        top: FoxSpace.xs,
                        bottom:
                            FoxSpace.lg + MediaQuery.paddingOf(context).bottom,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final problem in problems)
                            ProblemTile(
                              problem: problem,
                              onChangeAddress: () =>
                                  _panel.currentState?.open(),
                              onEditCart: () =>
                                  backToCart(GoRouter.of(context)),
                              enabled: !quote.isLoading,
                            ),
                          if (place is PlaceFailed)
                            ListTile(
                              key: const Key('place-failure'),
                              title: Text(_failureText(l10n, place.failure)),
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: FoxSpace.lg,
                            ),
                            child: _address(point),
                          ),
                          gap,
                          KeyedSubtree(
                            key: _places[FormProblem.notePhone],
                            child: NotePart(wrong: _wrong, onLeft: _noteLeft),
                          ),
                          gap,
                          const Divider(),
                          if (q != null) ..._payIn(l10n, q),
                          ..._codeField(l10n, cart, enabled: !sending),
                          if (q != null)
                            ..._codes(l10n, q, cart, enabled: !sending),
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
                                      l10n.formatMoney(
                                        q.money.total,
                                        q.currency,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  static const _lowGap = 14.0;

  Widget _address(DeliveryPointState point) {
    final unsaved = point is PointChecked && point.addressId == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (AddressTell.says(point))
          Padding(
            padding: const EdgeInsets.only(bottom: FoxSpace.md),
            child: AddressTell(
              point: point,
              onRetry: () => _retry(point),
              onChange: () => _panel.currentState?.open(),
              onAdjust: () {
                if (point case PointChecked(point: final at)) {
                  unawaited(_adjustPin(at));
                }
              },
            ),
          ),
        AddressCard(
          panel: _panel,
          onChosen: () => _addressSettled = true,
          above: unsaved,
        ),
        if (unsaved)
          AddressForm(
            wrong: _wrong,
            places: _places,
            onEdit: () => _addressSettled = true,
          ),
      ],
    );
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
          title: Text(
            ref.watch(quoteProvider).value?.quote.promoCode?.code ?? code,
          ),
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
            decoration: InputDecoration(label: Text(l10n.customerCodeEnter)),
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
      final shown =
          ref.read(quoteProvider).value?.quote.promoCode?.code ?? current;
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
