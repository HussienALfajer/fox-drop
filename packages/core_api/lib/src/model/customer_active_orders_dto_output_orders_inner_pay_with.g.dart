// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'customer_active_orders_dto_output_orders_inner_pay_with.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CustomerActiveOrdersDtoOutputOrdersInnerPayWith
    extends CustomerActiveOrdersDtoOutputOrdersInnerPayWith {
  @override
  final String amount;
  @override
  final String currency;
  @override
  final String change;

  factory _$CustomerActiveOrdersDtoOutputOrdersInnerPayWith([
    void Function(CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder)?
    updates,
  ]) =>
      (CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder()
            ..update(updates))
          ._build();

  _$CustomerActiveOrdersDtoOutputOrdersInnerPayWith._({
    required this.amount,
    required this.currency,
    required this.change,
  }) : super._();
  @override
  CustomerActiveOrdersDtoOutputOrdersInnerPayWith rebuild(
    void Function(CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder)
    updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder toBuilder() =>
      CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CustomerActiveOrdersDtoOutputOrdersInnerPayWith &&
        amount == other.amount &&
        currency == other.currency &&
        change == other.change;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jc(_$hash, currency.hashCode);
    _$hash = $jc(_$hash, change.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(
            r'CustomerActiveOrdersDtoOutputOrdersInnerPayWith',
          )
          ..add('amount', amount)
          ..add('currency', currency)
          ..add('change', change))
        .toString();
  }
}

class CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder
    implements
        Builder<
          CustomerActiveOrdersDtoOutputOrdersInnerPayWith,
          CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder
        > {
  _$CustomerActiveOrdersDtoOutputOrdersInnerPayWith? _$v;

  String? _amount;
  String? get amount => _$this._amount;
  set amount(String? amount) => _$this._amount = amount;

  String? _currency;
  String? get currency => _$this._currency;
  set currency(String? currency) => _$this._currency = currency;

  String? _change;
  String? get change => _$this._change;
  set change(String? change) => _$this._change = change;

  CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder() {
    CustomerActiveOrdersDtoOutputOrdersInnerPayWith._defaults(this);
  }

  CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _amount = $v.amount;
      _currency = $v.currency;
      _change = $v.change;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CustomerActiveOrdersDtoOutputOrdersInnerPayWith other) {
    _$v = other as _$CustomerActiveOrdersDtoOutputOrdersInnerPayWith;
  }

  @override
  void update(
    void Function(CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder)?
    updates,
  ) {
    if (updates != null) updates(this);
  }

  @override
  CustomerActiveOrdersDtoOutputOrdersInnerPayWith build() => _build();

  _$CustomerActiveOrdersDtoOutputOrdersInnerPayWith _build() {
    final _$result =
        _$v ??
        _$CustomerActiveOrdersDtoOutputOrdersInnerPayWith._(
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'CustomerActiveOrdersDtoOutputOrdersInnerPayWith',
            'amount',
          ),
          currency: BuiltValueNullFieldError.checkNotNull(
            currency,
            r'CustomerActiveOrdersDtoOutputOrdersInnerPayWith',
            'currency',
          ),
          change: BuiltValueNullFieldError.checkNotNull(
            change,
            r'CustomerActiveOrdersDtoOutputOrdersInnerPayWith',
            'change',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
