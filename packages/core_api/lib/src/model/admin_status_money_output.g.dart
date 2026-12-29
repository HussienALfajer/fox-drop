// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_status_money_output.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AdminStatusMoneyOutput extends AdminStatusMoneyOutput {
  @override
  final String amount;
  @override
  final String currency;

  factory _$AdminStatusMoneyOutput([
    void Function(AdminStatusMoneyOutputBuilder)? updates,
  ]) => (AdminStatusMoneyOutputBuilder()..update(updates))._build();

  _$AdminStatusMoneyOutput._({required this.amount, required this.currency})
    : super._();
  @override
  AdminStatusMoneyOutput rebuild(
    void Function(AdminStatusMoneyOutputBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  AdminStatusMoneyOutputBuilder toBuilder() =>
      AdminStatusMoneyOutputBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AdminStatusMoneyOutput &&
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
    return (newBuiltValueToStringHelper(r'AdminStatusMoneyOutput')
          ..add('amount', amount)
          ..add('currency', currency))
        .toString();
  }
}

class AdminStatusMoneyOutputBuilder
    implements Builder<AdminStatusMoneyOutput, AdminStatusMoneyOutputBuilder> {
  _$AdminStatusMoneyOutput? _$v;

  String? _amount;
  String? get amount => _$this._amount;
  set amount(String? amount) => _$this._amount = amount;

  String? _currency;
  String? get currency => _$this._currency;
  set currency(String? currency) => _$this._currency = currency;

  AdminStatusMoneyOutputBuilder() {
    AdminStatusMoneyOutput._defaults(this);
  }

  AdminStatusMoneyOutputBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _amount = $v.amount;
      _currency = $v.currency;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AdminStatusMoneyOutput other) {
    _$v = other as _$AdminStatusMoneyOutput;
  }

  @override
  void update(void Function(AdminStatusMoneyOutputBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AdminStatusMoneyOutput build() => _build();

  _$AdminStatusMoneyOutput _build() {
    final _$result =
        _$v ??
        _$AdminStatusMoneyOutput._(
          amount: BuiltValueNullFieldError.checkNotNull(
            amount,
            r'AdminStatusMoneyOutput',
            'amount',
          ),
          currency: BuiltValueNullFieldError.checkNotNull(
            currency,
            r'AdminStatusMoneyOutput',
            'currency',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
