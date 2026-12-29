// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_status_money.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AdminStatusMoney extends AdminStatusMoney {
  @override
  final String amount;
  @override
  final String currency;

  factory _$AdminStatusMoney([
    void Function(AdminStatusMoneyBuilder)? updates,
  ]) => (AdminStatusMoneyBuilder()..update(updates))._build();

  _$AdminStatusMoney._({required this.amount, required this.currency})
    : super._();
  @override
  AdminStatusMoney rebuild(void Function(AdminStatusMoneyBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  AdminStatusMoneyBuilder toBuilder() =>
      AdminStatusMoneyBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AdminStatusMoney &&
        amount == other.amount &&
        currency == other.currency;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, amount.hashCode);
    _$hash = $jc(_$hash, currency.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'AdminStatusMoney')
          ..add('amount', amount)
          ..add('currency', currency))
        .toString();
  }
}

class AdminStatusMoneyBuilder
    implements Builder<AdminStatusMoney, AdminStatusMoneyBuilder> {
  _$AdminStatusMoney? _$v;

  String? _amount;
  String? get amount => _$this._amount;
  set amount(String? amount) => _$this._amount = amount;

  String? _currency;
  String? get currency => _$this._currency;
  set currency(String? currency) => _$this._currency = currency;

  AdminStatusMoneyBuilder() {
    AdminStatusMoney._defaults(this);
  }

  AdminStatusMoneyBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _amount = $v.amount;
      _currency = $v.currency;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AdminStatusMoney other) {
    _$v = other as _$AdminStatusMoney;
  }

  @override
  void update(void Function(AdminStatusMoneyBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AdminStatusMoney build() => _build();

  _$AdminStatusMoney _build() {
    final _$result =
        _$v ??
        _$AdminStatusMoney._(
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'AdminStatusMoney',
            'amount',
          ),
          currency: BuiltValueNullFieldError.checkNotNull(
            currency,
            r'AdminStatusMoney',
            'currency',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
