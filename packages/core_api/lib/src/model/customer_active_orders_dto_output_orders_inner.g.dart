// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'customer_active_orders_dto_output_orders_inner.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum
_$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_placed =
    const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum._('placed');
const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum
_$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_accepted =
    const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum._('accepted');
const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum
_$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_ready =
    const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum._('ready');
const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum
_$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_pickedUp =
    const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum._('pickedUp');
const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum
_$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_arrived =
    const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum._('arrived');
const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum
_$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_delivered =
    const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum._('delivered');
const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum
_$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_rejected =
    const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum._('rejected');
const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum
_$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_cancelled =
    const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum._('cancelled');
const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum
_$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_failed =
    const CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum._('failed');

CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum
_$customerActiveOrdersDtoOutputOrdersInnerStatusEnumValueOf(String name) {
  switch (name) {
    case 'placed':
      return _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_placed;
    case 'accepted':
      return _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_accepted;
    case 'ready':
      return _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_ready;
    case 'pickedUp':
      return _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_pickedUp;
    case 'arrived':
      return _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_arrived;
    case 'delivered':
      return _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_delivered;
    case 'rejected':
      return _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_rejected;
    case 'cancelled':
      return _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_cancelled;
    case 'failed':
      return _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_failed;
    default:
      throw ArgumentError(name);
  }
}

final BuiltSet<CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum>
_$customerActiveOrdersDtoOutputOrdersInnerStatusEnumValues =
    BuiltSet<CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum>(
      const <CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum>[
        _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_placed,
        _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_accepted,
        _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_ready,
        _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_pickedUp,
        _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_arrived,
        _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_delivered,
        _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_rejected,
        _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_cancelled,
        _$customerActiveOrdersDtoOutputOrdersInnerStatusEnum_failed,
      ],
    );

Serializer<CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum>
_$customerActiveOrdersDtoOutputOrdersInnerStatusEnumSerializer =
    _$CustomerActiveOrdersDtoOutputOrdersInnerStatusEnumSerializer();

class _$CustomerActiveOrdersDtoOutputOrdersInnerStatusEnumSerializer
    implements
        PrimitiveSerializer<
          CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum
        > {
  static const Map<String, Object> _toWire = const <String, Object>{
    'placed': 'placed',
    'accepted': 'accepted',
    'ready': 'ready',
    'pickedUp': 'picked_up',
    'arrived': 'arrived',
    'delivered': 'delivered',
    'rejected': 'rejected',
    'cancelled': 'cancelled',
    'failed': 'failed',
  };
  static const Map<Object, String> _fromWire = const <Object, String>{
    'placed': 'placed',
    'accepted': 'accepted',
    'ready': 'ready',
    'picked_up': 'pickedUp',
    'arrived': 'arrived',
    'delivered': 'delivered',
    'rejected': 'rejected',
    'cancelled': 'cancelled',
    'failed': 'failed',
  };

  @override
  final Iterable<Type> types = const <Type>[
    CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum,
  ];
  @override
  final String wireName = 'CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum';

  @override
  Object serialize(
    Serializers serializers,
    CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum object, {
    FullType specifiedType = FullType.unspecified,
  }) => _toWire[object.name] ?? object.name;

  @override
  CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) => CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum.valueOf(
    _fromWire[serialized] ?? (serialized is String ? serialized : ''),
  );
}

class _$CustomerActiveOrdersDtoOutputOrdersInner
    extends CustomerActiveOrdersDtoOutputOrdersInner {
  @override
  final String id;
  @override
  final String number;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerRedeliveryOf? redeliveryOf;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum status;
  @override
  final int version;
  @override
  final DateTime placedAt;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerReport? report;
  @override
  final DateTime? reportUntil;
  @override
  final BuiltList<CustomerActiveOrdersDtoOutputOrdersInnerRedeliveriesInner?>
  redeliveries;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerRating? rating;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerLateCode? lateCode;
  @override
  final DateTime? promisedAt;
  @override
  final DateTime? lateApologyAt;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerDoorPing? doorPing;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerItemReport? itemReport;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerCancellation? cancellation;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerRejection? rejection;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerOutcome? outcome;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerDelivery? delivery;
  @override
  final bool orderAgain;
  @override
  final BuiltList<CustomerActiveOrdersDtoOutputOrdersInnerTimelineInner>
  timeline;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerRestaurant restaurant;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerCaptain? captain;
  @override
  final String currency;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerMoney money;
  @override
  final String? promoCode;
  @override
  final BuiltList<CaptainWentOfflineDtoOutputHandIn?> equivalents;
  @override
  final BuiltList<CustomerActiveOrdersDtoOutputOrdersInnerLinesInner> lines;
  @override
  final BuiltList<CustomerActiveOrdersDtoOutputOrdersInnerRemovedLinesInner>
  removedLines;
  @override
  final bool edited;
  @override
  final String? payIn;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerPayWith? payWith;
  @override
  final String? note;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerEstimate estimate;
  @override
  final CustomerActiveOrdersDtoOutputOrdersInnerAddress address;

  factory _$CustomerActiveOrdersDtoOutputOrdersInner([
    void Function(CustomerActiveOrdersDtoOutputOrdersInnerBuilder)? updates,
  ]) => (CustomerActiveOrdersDtoOutputOrdersInnerBuilder()..update(updates))
      ._build();

  _$CustomerActiveOrdersDtoOutputOrdersInner._({
    required this.id,
    required this.number,
    this.redeliveryOf,
    required this.status,
    required this.version,
    required this.placedAt,
    this.report,
    this.reportUntil,
    required this.redeliveries,
    this.rating,
    this.lateCode,
    this.promisedAt,
    this.lateApologyAt,
    this.doorPing,
    this.itemReport,
    this.cancellation,
    this.rejection,
    this.outcome,
    this.delivery,
    required this.orderAgain,
    required this.timeline,
    required this.restaurant,
    this.captain,
    required this.currency,
    required this.money,
    this.promoCode,
    required this.equivalents,
    required this.lines,
    required this.removedLines,
    required this.edited,
    this.payIn,
    this.payWith,
    this.note,
    required this.estimate,
    required this.address,
  }) : super._();
  @override
  CustomerActiveOrdersDtoOutputOrdersInner rebuild(
    void Function(CustomerActiveOrdersDtoOutputOrdersInnerBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  CustomerActiveOrdersDtoOutputOrdersInnerBuilder toBuilder() =>
      CustomerActiveOrdersDtoOutputOrdersInnerBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CustomerActiveOrdersDtoOutputOrdersInner &&
        id == other.id &&
        number == other.number &&
        redeliveryOf == other.redeliveryOf &&
        status == other.status &&
        version == other.version &&
        placedAt == other.placedAt &&
        report == other.report &&
        reportUntil == other.reportUntil &&
        redeliveries == other.redeliveries &&
        rating == other.rating &&
        lateCode == other.lateCode &&
        promisedAt == other.promisedAt &&
        lateApologyAt == other.lateApologyAt &&
        doorPing == other.doorPing &&
        itemReport == other.itemReport &&
        cancellation == other.cancellation &&
        rejection == other.rejection &&
        outcome == other.outcome &&
        delivery == other.delivery &&
        orderAgain == other.orderAgain &&
        timeline == other.timeline &&
        restaurant == other.restaurant &&
        captain == other.captain &&
        currency == other.currency &&
        money == other.money &&
        promoCode == other.promoCode &&
        equivalents == other.equivalents &&
        lines == other.lines &&
        removedLines == other.removedLines &&
        edited == other.edited &&
        payIn == other.payIn &&
        payWith == other.payWith &&
        note == other.note &&
        estimate == other.estimate &&
        address == other.address;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, number.hashCode);
    _$hash = $jc(_$hash, redeliveryOf.hashCode);
    _$hash = $jc(_$hash, status.hashCode);
    _$hash = $jc(_$hash, version.hashCode);
    _$hash = $jc(_$hash, placedAt.hashCode);
    _$hash = $jc(_$hash, report.hashCode);
    _$hash = $jc(_$hash, reportUntil.hashCode);
    _$hash = $jc(_$hash, redeliveries.hashCode);
    _$hash = $jc(_$hash, rating.hashCode);
    _$hash = $jc(_$hash, lateCode.hashCode);
    _$hash = $jc(_$hash, promisedAt.hashCode);
    _$hash = $jc(_$hash, lateApologyAt.hashCode);
    _$hash = $jc(_$hash, doorPing.hashCode);
    _$hash = $jc(_$hash, itemReport.hashCode);
    _$hash = $jc(_$hash, cancellation.hashCode);
    _$hash = $jc(_$hash, rejection.hashCode);
    _$hash = $jc(_$hash, outcome.hashCode);
    _$hash = $jc(_$hash, delivery.hashCode);
    _$hash = $jc(_$hash, orderAgain.hashCode);
    _$hash = $jc(_$hash, timeline.hashCode);
    _$hash = $jc(_$hash, restaurant.hashCode);
    _$hash = $jc(_$hash, captain.hashCode);
    _$hash = $jc(_$hash, currency.hashCode);
    _$hash = $jc(_$hash, money.hashCode);
    _$hash = $jc(_$hash, promoCode.hashCode);
    _$hash = $jc(_$hash, equivalents.hashCode);
    _$hash = $jc(_$hash, lines.hashCode);
    _$hash = $jc(_$hash, removedLines.hashCode);
    _$hash = $jc(_$hash, edited.hashCode);
    _$hash = $jc(_$hash, payIn.hashCode);
    _$hash = $jc(_$hash, payWith.hashCode);
    _$hash = $jc(_$hash, note.hashCode);
    _$hash = $jc(_$hash, estimate.hashCode);
    _$hash = $jc(_$hash, address.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(
            r'CustomerActiveOrdersDtoOutputOrdersInner',
          )
          ..add('id', id)
          ..add('number', number)
          ..add('redeliveryOf', redeliveryOf)
          ..add('status', status)
          ..add('version', version)
          ..add('placedAt', placedAt)
          ..add('report', report)
          ..add('reportUntil', reportUntil)
          ..add('redeliveries', redeliveries)
          ..add('rating', rating)
          ..add('lateCode', lateCode)
          ..add('promisedAt', promisedAt)
          ..add('lateApologyAt', lateApologyAt)
          ..add('doorPing', doorPing)
          ..add('itemReport', itemReport)
          ..add('cancellation', cancellation)
          ..add('rejection', rejection)
          ..add('outcome', outcome)
          ..add('delivery', delivery)
          ..add('orderAgain', orderAgain)
          ..add('timeline', timeline)
          ..add('restaurant', restaurant)
          ..add('captain', captain)
          ..add('currency', currency)
          ..add('money', money)
          ..add('promoCode', promoCode)
          ..add('equivalents', equivalents)
          ..add('lines', lines)
          ..add('removedLines', removedLines)
          ..add('edited', edited)
          ..add('payIn', payIn)
          ..add('payWith', payWith)
          ..add('note', note)
          ..add('estimate', estimate)
          ..add('address', address))
        .toString();
  }
}

class CustomerActiveOrdersDtoOutputOrdersInnerBuilder
    implements
        Builder<
          CustomerActiveOrdersDtoOutputOrdersInner,
          CustomerActiveOrdersDtoOutputOrdersInnerBuilder
        > {
  _$CustomerActiveOrdersDtoOutputOrdersInner? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  String? _number;
  String? get number => _$this._number;
  set number(String? number) => _$this._number = number;

  CustomerActiveOrdersDtoOutputOrdersInnerRedeliveryOfBuilder? _redeliveryOf;
  CustomerActiveOrdersDtoOutputOrdersInnerRedeliveryOfBuilder
  get redeliveryOf => _$this._redeliveryOf ??=
      CustomerActiveOrdersDtoOutputOrdersInnerRedeliveryOfBuilder();
  set redeliveryOf(
    CustomerActiveOrdersDtoOutputOrdersInnerRedeliveryOfBuilder? redeliveryOf,
  ) => _$this._redeliveryOf = redeliveryOf;

  CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum? _status;
  CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum? get status =>
      _$this._status;
  set status(CustomerActiveOrdersDtoOutputOrdersInnerStatusEnum? status) =>
      _$this._status = status;

  int? _version;
  int? get version => _$this._version;
  set version(int? version) => _$this._version = version;

  DateTime? _placedAt;
  DateTime? get placedAt => _$this._placedAt;
  set placedAt(DateTime? placedAt) => _$this._placedAt = placedAt;

  CustomerActiveOrdersDtoOutputOrdersInnerReportBuilder? _report;
  CustomerActiveOrdersDtoOutputOrdersInnerReportBuilder get report =>
      _$this._report ??=
          CustomerActiveOrdersDtoOutputOrdersInnerReportBuilder();
  set report(CustomerActiveOrdersDtoOutputOrdersInnerReportBuilder? report) =>
      _$this._report = report;

  DateTime? _reportUntil;
  DateTime? get reportUntil => _$this._reportUntil;
  set reportUntil(DateTime? reportUntil) => _$this._reportUntil = reportUntil;

  ListBuilder<CustomerActiveOrdersDtoOutputOrdersInnerRedeliveriesInner?>?
  _redeliveries;
  ListBuilder<CustomerActiveOrdersDtoOutputOrdersInnerRedeliveriesInner?>
  get redeliveries => _$this._redeliveries ??=
      ListBuilder<CustomerActiveOrdersDtoOutputOrdersInnerRedeliveriesInner?>();
  set redeliveries(
    ListBuilder<CustomerActiveOrdersDtoOutputOrdersInnerRedeliveriesInner?>?
    redeliveries,
  ) => _$this._redeliveries = redeliveries;

  CustomerActiveOrdersDtoOutputOrdersInnerRatingBuilder? _rating;
  CustomerActiveOrdersDtoOutputOrdersInnerRatingBuilder get rating =>
      _$this._rating ??=
          CustomerActiveOrdersDtoOutputOrdersInnerRatingBuilder();
  set rating(CustomerActiveOrdersDtoOutputOrdersInnerRatingBuilder? rating) =>
      _$this._rating = rating;

  CustomerActiveOrdersDtoOutputOrdersInnerLateCodeBuilder? _lateCode;
  CustomerActiveOrdersDtoOutputOrdersInnerLateCodeBuilder get lateCode =>
      _$this._lateCode ??=
          CustomerActiveOrdersDtoOutputOrdersInnerLateCodeBuilder();
  set lateCode(
    CustomerActiveOrdersDtoOutputOrdersInnerLateCodeBuilder? lateCode,
  ) => _$this._lateCode = lateCode;

  DateTime? _promisedAt;
  DateTime? get promisedAt => _$this._promisedAt;
  set promisedAt(DateTime? promisedAt) => _$this._promisedAt = promisedAt;

  DateTime? _lateApologyAt;
  DateTime? get lateApologyAt => _$this._lateApologyAt;
  set lateApologyAt(DateTime? lateApologyAt) =>
      _$this._lateApologyAt = lateApologyAt;

  CustomerActiveOrdersDtoOutputOrdersInnerDoorPingBuilder? _doorPing;
  CustomerActiveOrdersDtoOutputOrdersInnerDoorPingBuilder get doorPing =>
      _$this._doorPing ??=
          CustomerActiveOrdersDtoOutputOrdersInnerDoorPingBuilder();
  set doorPing(
    CustomerActiveOrdersDtoOutputOrdersInnerDoorPingBuilder? doorPing,
  ) => _$this._doorPing = doorPing;

  CustomerActiveOrdersDtoOutputOrdersInnerItemReportBuilder? _itemReport;
  CustomerActiveOrdersDtoOutputOrdersInnerItemReportBuilder get itemReport =>
      _$this._itemReport ??=
          CustomerActiveOrdersDtoOutputOrdersInnerItemReportBuilder();
  set itemReport(
    CustomerActiveOrdersDtoOutputOrdersInnerItemReportBuilder? itemReport,
  ) => _$this._itemReport = itemReport;

  CustomerActiveOrdersDtoOutputOrdersInnerCancellationBuilder? _cancellation;
  CustomerActiveOrdersDtoOutputOrdersInnerCancellationBuilder
  get cancellation => _$this._cancellation ??=
      CustomerActiveOrdersDtoOutputOrdersInnerCancellationBuilder();
  set cancellation(
    CustomerActiveOrdersDtoOutputOrdersInnerCancellationBuilder? cancellation,
  ) => _$this._cancellation = cancellation;

  CustomerActiveOrdersDtoOutputOrdersInnerRejectionBuilder? _rejection;
  CustomerActiveOrdersDtoOutputOrdersInnerRejectionBuilder get rejection =>
      _$this._rejection ??=
          CustomerActiveOrdersDtoOutputOrdersInnerRejectionBuilder();
  set rejection(
    CustomerActiveOrdersDtoOutputOrdersInnerRejectionBuilder? rejection,
  ) => _$this._rejection = rejection;

  CustomerActiveOrdersDtoOutputOrdersInnerOutcomeBuilder? _outcome;
  CustomerActiveOrdersDtoOutputOrdersInnerOutcomeBuilder get outcome =>
      _$this._outcome ??=
          CustomerActiveOrdersDtoOutputOrdersInnerOutcomeBuilder();
  set outcome(
    CustomerActiveOrdersDtoOutputOrdersInnerOutcomeBuilder? outcome,
  ) => _$this._outcome = outcome;

  CustomerActiveOrdersDtoOutputOrdersInnerDeliveryBuilder? _delivery;
  CustomerActiveOrdersDtoOutputOrdersInnerDeliveryBuilder get delivery =>
      _$this._delivery ??=
          CustomerActiveOrdersDtoOutputOrdersInnerDeliveryBuilder();
  set delivery(
    CustomerActiveOrdersDtoOutputOrdersInnerDeliveryBuilder? delivery,
  ) => _$this._delivery = delivery;

  bool? _orderAgain;
  bool? get orderAgain => _$this._orderAgain;
  set orderAgain(bool? orderAgain) => _$this._orderAgain = orderAgain;

  ListBuilder<CustomerActiveOrdersDtoOutputOrdersInnerTimelineInner>? _timeline;
  ListBuilder<CustomerActiveOrdersDtoOutputOrdersInnerTimelineInner>
  get timeline => _$this._timeline ??=
      ListBuilder<CustomerActiveOrdersDtoOutputOrdersInnerTimelineInner>();
  set timeline(
    ListBuilder<CustomerActiveOrdersDtoOutputOrdersInnerTimelineInner>?
    timeline,
  ) => _$this._timeline = timeline;

  CustomerActiveOrdersDtoOutputOrdersInnerRestaurantBuilder? _restaurant;
  CustomerActiveOrdersDtoOutputOrdersInnerRestaurantBuilder get restaurant =>
      _$this._restaurant ??=
          CustomerActiveOrdersDtoOutputOrdersInnerRestaurantBuilder();
  set restaurant(
    CustomerActiveOrdersDtoOutputOrdersInnerRestaurantBuilder? restaurant,
  ) => _$this._restaurant = restaurant;

  CustomerActiveOrdersDtoOutputOrdersInnerCaptainBuilder? _captain;
  CustomerActiveOrdersDtoOutputOrdersInnerCaptainBuilder get captain =>
      _$this._captain ??=
          CustomerActiveOrdersDtoOutputOrdersInnerCaptainBuilder();
  set captain(
    CustomerActiveOrdersDtoOutputOrdersInnerCaptainBuilder? captain,
  ) => _$this._captain = captain;

  String? _currency;
  String? get currency => _$this._currency;
  set currency(String? currency) => _$this._currency = currency;

  CustomerActiveOrdersDtoOutputOrdersInnerMoneyBuilder? _money;
  CustomerActiveOrdersDtoOutputOrdersInnerMoneyBuilder get money =>
      _$this._money ??= CustomerActiveOrdersDtoOutputOrdersInnerMoneyBuilder();
  set money(CustomerActiveOrdersDtoOutputOrdersInnerMoneyBuilder? money) =>
      _$this._money = money;

  String? _promoCode;
  String? get promoCode => _$this._promoCode;
  set promoCode(String? promoCode) => _$this._promoCode = promoCode;

  ListBuilder<CaptainWentOfflineDtoOutputHandIn?>? _equivalents;
  ListBuilder<CaptainWentOfflineDtoOutputHandIn?> get equivalents =>
      _$this._equivalents ??= ListBuilder<CaptainWentOfflineDtoOutputHandIn?>();
  set equivalents(
    ListBuilder<CaptainWentOfflineDtoOutputHandIn?>? equivalents,
  ) => _$this._equivalents = equivalents;

  ListBuilder<CustomerActiveOrdersDtoOutputOrdersInnerLinesInner>? _lines;
  ListBuilder<CustomerActiveOrdersDtoOutputOrdersInnerLinesInner> get lines =>
      _$this._lines ??=
          ListBuilder<CustomerActiveOrdersDtoOutputOrdersInnerLinesInner>();
  set lines(
    ListBuilder<CustomerActiveOrdersDtoOutputOrdersInnerLinesInner>? lines,
  ) => _$this._lines = lines;

  ListBuilder<CustomerActiveOrdersDtoOutputOrdersInnerRemovedLinesInner>?
  _removedLines;
  ListBuilder<CustomerActiveOrdersDtoOutputOrdersInnerRemovedLinesInner>
  get removedLines => _$this._removedLines ??=
      ListBuilder<CustomerActiveOrdersDtoOutputOrdersInnerRemovedLinesInner>();
  set removedLines(
    ListBuilder<CustomerActiveOrdersDtoOutputOrdersInnerRemovedLinesInner>?
    removedLines,
  ) => _$this._removedLines = removedLines;

  bool? _edited;
  bool? get edited => _$this._edited;
  set edited(bool? edited) => _$this._edited = edited;

  String? _payIn;
  String? get payIn => _$this._payIn;
  set payIn(String? payIn) => _$this._payIn = payIn;

  CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder? _payWith;
  CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder get payWith =>
      _$this._payWith ??=
          CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder();
  set payWith(
    CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder? payWith,
  ) => _$this._payWith = payWith;

  String? _note;
  String? get note => _$this._note;
  set note(String? note) => _$this._note = note;

  CustomerActiveOrdersDtoOutputOrdersInnerEstimateBuilder? _estimate;
  CustomerActiveOrdersDtoOutputOrdersInnerEstimateBuilder get estimate =>
      _$this._estimate ??=
          CustomerActiveOrdersDtoOutputOrdersInnerEstimateBuilder();
  set estimate(
    CustomerActiveOrdersDtoOutputOrdersInnerEstimateBuilder? estimate,
  ) => _$this._estimate = estimate;

  CustomerActiveOrdersDtoOutputOrdersInnerAddressBuilder? _address;
  CustomerActiveOrdersDtoOutputOrdersInnerAddressBuilder get address =>
      _$this._address ??=
          CustomerActiveOrdersDtoOutputOrdersInnerAddressBuilder();
  set address(
    CustomerActiveOrdersDtoOutputOrdersInnerAddressBuilder? address,
  ) => _$this._address = address;

  CustomerActiveOrdersDtoOutputOrdersInnerBuilder() {
    CustomerActiveOrdersDtoOutputOrdersInner._defaults(this);
  }

  CustomerActiveOrdersDtoOutputOrdersInnerBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _number = $v.number;
      _redeliveryOf = $v.redeliveryOf?.toBuilder();
      _status = $v.status;
      _version = $v.version;
      _placedAt = $v.placedAt;
      _report = $v.report?.toBuilder();
      _reportUntil = $v.reportUntil;
      _redeliveries = $v.redeliveries.toBuilder();
      _rating = $v.rating?.toBuilder();
      _lateCode = $v.lateCode?.toBuilder();
      _promisedAt = $v.promisedAt;
      _lateApologyAt = $v.lateApologyAt;
      _doorPing = $v.doorPing?.toBuilder();
      _itemReport = $v.itemReport?.toBuilder();
      _cancellation = $v.cancellation?.toBuilder();
      _rejection = $v.rejection?.toBuilder();
      _outcome = $v.outcome?.toBuilder();
      _delivery = $v.delivery?.toBuilder();
      _orderAgain = $v.orderAgain;
      _timeline = $v.timeline.toBuilder();
      _restaurant = $v.restaurant.toBuilder();
      _captain = $v.captain?.toBuilder();
      _currency = $v.currency;
      _money = $v.money.toBuilder();
      _promoCode = $v.promoCode;
      _equivalents = $v.equivalents.toBuilder();
      _lines = $v.lines.toBuilder();
      _removedLines = $v.removedLines.toBuilder();
      _edited = $v.edited;
      _payIn = $v.payIn;
      _payWith = $v.payWith?.toBuilder();
      _note = $v.note;
      _estimate = $v.estimate.toBuilder();
      _address = $v.address.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CustomerActiveOrdersDtoOutputOrdersInner other) {
    _$v = other as _$CustomerActiveOrdersDtoOutputOrdersInner;
  }

  @override
  void update(
    void Function(CustomerActiveOrdersDtoOutputOrdersInnerBuilder)? updates,
  ) {
    if (updates != null) updates(this);
  }

  @override
  CustomerActiveOrdersDtoOutputOrdersInner build() => _build();

  _$CustomerActiveOrdersDtoOutputOrdersInner _build() {
    _$CustomerActiveOrdersDtoOutputOrdersInner _$result;
    try {
      _$result =
          _$v ??
          _$CustomerActiveOrdersDtoOutputOrdersInner._(
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'CustomerActiveOrdersDtoOutputOrdersInner',
              'id',
            ),
            number: BuiltValueNullFieldError.checkNotNull(
              number,
              r'CustomerActiveOrdersDtoOutputOrdersInner',
              'number',
            ),
            redeliveryOf: _redeliveryOf?.build(),
            status: BuiltValueNullFieldError.checkNotNull(
              status,
              r'CustomerActiveOrdersDtoOutputOrdersInner',
              'status',
            ),
            version: BuiltValueNullFieldError.checkNotNull(
              version,
              r'CustomerActiveOrdersDtoOutputOrdersInner',
              'version',
            ),
            placedAt: BuiltValueNullFieldError.checkNotNull(
              placedAt,
              r'CustomerActiveOrdersDtoOutputOrdersInner',
              'placedAt',
            ),
            report: _report?.build(),
            reportUntil: reportUntil,
            redeliveries: redeliveries.build(),
            rating: _rating?.build(),
            lateCode: _lateCode?.build(),
            promisedAt: promisedAt,
            lateApologyAt: lateApologyAt,
            doorPing: _doorPing?.build(),
            itemReport: _itemReport?.build(),
            cancellation: _cancellation?.build(),
            rejection: _rejection?.build(),
            outcome: _outcome?.build(),
            delivery: _delivery?.build(),
            orderAgain: BuiltValueNullFieldError.checkNotNull(
              orderAgain,
              r'CustomerActiveOrdersDtoOutputOrdersInner',
              'orderAgain',
            ),
            timeline: timeline.build(),
            restaurant: restaurant.build(),
            captain: _captain?.build(),
            currency: BuiltValueNullFieldError.checkNotNull(
              currency,
              r'CustomerActiveOrdersDtoOutputOrdersInner',
              'currency',
            ),
            money: money.build(),
            promoCode: promoCode,
            equivalents: equivalents.build(),
            lines: lines.build(),
            removedLines: removedLines.build(),
            edited: BuiltValueNullFieldError.checkNotNull(
              edited,
              r'CustomerActiveOrdersDtoOutputOrdersInner',
              'edited',
            ),
            payIn: payIn,
            payWith: _payWith?.build(),
            note: note,
            estimate: estimate.build(),
            address: address.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'redeliveryOf';
        _redeliveryOf?.build();

        _$failedField = 'report';
        _report?.build();

        _$failedField = 'redeliveries';
        redeliveries.build();
        _$failedField = 'rating';
        _rating?.build();
        _$failedField = 'lateCode';
        _lateCode?.build();

        _$failedField = 'doorPing';
        _doorPing?.build();
        _$failedField = 'itemReport';
        _itemReport?.build();
        _$failedField = 'cancellation';
        _cancellation?.build();
        _$failedField = 'rejection';
        _rejection?.build();
        _$failedField = 'outcome';
        _outcome?.build();
        _$failedField = 'delivery';
        _delivery?.build();

        _$failedField = 'timeline';
        timeline.build();
        _$failedField = 'restaurant';
        restaurant.build();
        _$failedField = 'captain';
        _captain?.build();

        _$failedField = 'money';
        money.build();

        _$failedField = 'equivalents';
        equivalents.build();
        _$failedField = 'lines';
        lines.build();
        _$failedField = 'removedLines';
        removedLines.build();

        _$failedField = 'payWith';
        _payWith?.build();

        _$failedField = 'estimate';
        estimate.build();
        _$failedField = 'address';
        address.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'CustomerActiveOrdersDtoOutputOrdersInner',
          _$failedField,
          e.toString(),
        );
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
