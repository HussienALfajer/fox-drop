// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'customer_quote_dto_output_maximum_order.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CustomerQuoteDtoOutputMaximumOrder
    extends CustomerQuoteDtoOutputMaximumOrder {
  @override
  final String amount;
  @override
  final String currency;
  @override
  final bool exceeded;
  @override
  final String excess;

  factory _$CustomerQuoteDtoOutputMaximumOrder([
    void Function(CustomerQuoteDtoOutputMaximumOrderBuilder)? updates,
  ]) => (CustomerQuoteDtoOutputMaximumOrderBuilder()..update(updates))._build();

  _$CustomerQuoteDtoOutputMaximumOrder._({
    required this.amount,
    required this.currency,
    required this.exceeded,
    required this.excess,
  }) : super._();
  @override
  CustomerQuoteDtoOutputMaximumOrder rebuild(
    void Function(CustomerQuoteDtoOutputMaximumOrderBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  CustomerQuoteDtoOutputMaximumOrderBuilder toBuilder() =>
      CustomerQuoteDtoOutputMaximumOrderBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CustomerQuoteDtoOutputMaximumOrder &&
        amount == other.amount &&
        currency == other.currency &&
        exceeded == other.exceeded &&
        excess == other.excess;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jc(_$hash, currency.hashCode);
    _$hash = $jc(_$hash, exceeded.hashCode);
    _$hash = $jc(_$hash, excess.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'CustomerQuoteDtoOutputMaximumOrder')
          ..add('amount', amount)
          ..add('currency', currency)
          ..add('exceeded', exceeded)
          ..add('excess', excess))
        .toString();
  }
}

class CustomerQuoteDtoOutputMaximumOrderBuilder
    implements
        Builder<
          CustomerQuoteDtoOutputMaximumOrder,
          CustomerQuoteDtoOutputMaximumOrderBuilder
        > {
  _$CustomerQuoteDtoOutputMaximumOrder? _$v;

  String? _amount;
  String? get amount => _$this._amount;
  set amount(String? amount) => _$this._amount = amount;

  String? _currency;
  String? get currency => _$this._currency;
  set currency(String? currency) => _$this._currency = currency;

  bool? _exceeded;
  bool? get exceeded => _$this._exceeded;
  set exceeded(bool? exceeded) => _$this._exceeded = exceeded;

  String? _excess;
  String? get excess => _$this._excess;
  set excess(String? excess) => _$this._excess = excess;

  CustomerQuoteDtoOutputMaximumOrderBuilder() {
    CustomerQuoteDtoOutputMaximumOrder._defaults(this);
  }

  CustomerQuoteDtoOutputMaximumOrderBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _amount = $v.amount;
      _currency = $v.currency;
      _exceeded = $v.exceeded;
      _excess = $v.excess;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CustomerQuoteDtoOutputMaximumOrder other) {
    _$v = other as _$CustomerQuoteDtoOutputMaximumOrder;
  }

  @override
  void update(
    void Function(CustomerQuoteDtoOutputMaximumOrderBuilder)? updates,
  ) {
    if (updates != null) updates(this);
  }

  @override
  CustomerQuoteDtoOutputMaximumOrder build() => _build();

  _$CustomerQuoteDtoOutputMaximumOrder _build() {
    final _$result =
        _$v ??
        _$CustomerQuoteDtoOutputMaximumOrder._(
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'CustomerQuoteDtoOutputMaximumOrder',
            'amount',
          ),
          currency: BuiltValueNullFieldError.checkNotNull(
            currency,
            r'CustomerQuoteDtoOutputMaximumOrder',
            'currency',
          ),
          exceeded: BuiltValueNullFieldError.checkNotNull(
            exceeded,
            r'CustomerQuoteDtoOutputMaximumOrder',
            'exceeded',
          ),
          excess: BuiltValueNullFieldError.checkNotNull(
            excess,
            r'CustomerQuoteDtoOutputMaximumOrder',
            'excess',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
