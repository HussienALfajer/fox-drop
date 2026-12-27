// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'customer_order_history_dto_output_orders_inner_lines_inner.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$CustomerOrderHistoryDtoOutputOrdersInnerLinesInner
    extends CustomerOrderHistoryDtoOutputOrdersInnerLinesInner {
  @override
  final String name;
  @override
  final int quantity;

  factory _$CustomerOrderHistoryDtoOutputOrdersInnerLinesInner([
    void Function(CustomerOrderHistoryDtoOutputOrdersInnerLinesInnerBuilder)?
    updates,
  ]) =>
      (CustomerOrderHistoryDtoOutputOrdersInnerLinesInnerBuilder()
            ..update(updates))
          ._build();

  _$CustomerOrderHistoryDtoOutputOrdersInnerLinesInner._({
    required this.name,
    required this.quantity,
  }) : super._();
  @override
  CustomerOrderHistoryDtoOutputOrdersInnerLinesInner rebuild(
    void Function(CustomerOrderHistoryDtoOutputOrdersInnerLinesInnerBuilder)
    updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  CustomerOrderHistoryDtoOutputOrdersInnerLinesInnerBuilder toBuilder() =>
      CustomerOrderHistoryDtoOutputOrdersInnerLinesInnerBuilder()
        ..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is CustomerOrderHistoryDtoOutputOrdersInnerLinesInner &&
        name == other.name &&
        quantity == other.quantity;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jc(_$hash, quantity.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(
            r'CustomerOrderHistoryDtoOutputOrdersInnerLinesInner',
          )
          ..add('name', name)
          ..add('quantity', quantity))
        .toString();
  }
}

class CustomerOrderHistoryDtoOutputOrdersInnerLinesInnerBuilder
    implements
        Builder<
          CustomerOrderHistoryDtoOutputOrdersInnerLinesInner,
          CustomerOrderHistoryDtoOutputOrdersInnerLinesInnerBuilder
        > {
  _$CustomerOrderHistoryDtoOutputOrdersInnerLinesInner? _$v;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  int? _quantity;
  int? get quantity => _$this._quantity;
  set quantity(int? quantity) => _$this._quantity = quantity;

  CustomerOrderHistoryDtoOutputOrdersInnerLinesInnerBuilder() {
    CustomerOrderHistoryDtoOutputOrdersInnerLinesInner._defaults(this);
  }

  CustomerOrderHistoryDtoOutputOrdersInnerLinesInnerBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _name = $v.name;
      _quantity = $v.quantity;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(CustomerOrderHistoryDtoOutputOrdersInnerLinesInner other) {
    _$v = other as _$CustomerOrderHistoryDtoOutputOrdersInnerLinesInner;
  }

  @override
  void update(
    void Function(CustomerOrderHistoryDtoOutputOrdersInnerLinesInnerBuilder)?
    updates,
  ) {
    if (updates != null) updates(this);
  }

  @override
  CustomerOrderHistoryDtoOutputOrdersInnerLinesInner build() => _build();

  _$CustomerOrderHistoryDtoOutputOrdersInnerLinesInner _build() {
    final _$result =
        _$v ??
        _$CustomerOrderHistoryDtoOutputOrdersInnerLinesInner._(
          name: BuiltValueNullFieldError.checkNotNull(
            name,
            r'CustomerOrderHistoryDtoOutputOrdersInnerLinesInner',
            'name',
          ),
          quantity: BuiltValueNullFieldError.checkNotNull(
            quantity,
            r'CustomerOrderHistoryDtoOutputOrdersInnerLinesInner',
            'quantity',
          ),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
