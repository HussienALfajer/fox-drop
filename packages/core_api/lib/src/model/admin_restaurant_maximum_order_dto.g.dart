// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_restaurant_maximum_order_dto.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AdminRestaurantMaximumOrderDto extends AdminRestaurantMaximumOrderDto {
  @override
  final AdminStatusMoney? maximumOrder;

  factory _$AdminRestaurantMaximumOrderDto([
    void Function(AdminRestaurantMaximumOrderDtoBuilder)? updates,
  ]) => (AdminRestaurantMaximumOrderDtoBuilder()..update(updates))._build();

  _$AdminRestaurantMaximumOrderDto._({this.maximumOrder}) : super._();
  @override
  AdminRestaurantMaximumOrderDto rebuild(
    void Function(AdminRestaurantMaximumOrderDtoBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  AdminRestaurantMaximumOrderDtoBuilder toBuilder() =>
      AdminRestaurantMaximumOrderDtoBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AdminRestaurantMaximumOrderDto &&
        maximumOrder == other.maximumOrder;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, maximumOrder.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(
      r'AdminRestaurantMaximumOrderDto',
    )..add('maximumOrder', maximumOrder)).toString();
  }
}

class AdminRestaurantMaximumOrderDtoBuilder
    implements
        Builder<
          AdminRestaurantMaximumOrderDto,
          AdminRestaurantMaximumOrderDtoBuilder
        > {
  _$AdminRestaurantMaximumOrderDto? _$v;

  AdminStatusMoneyBuilder? _maximumOrder;
  AdminStatusMoneyBuilder get maximumOrder =>
      _$this._maximumOrder ??= AdminStatusMoneyBuilder();
  set maximumOrder(AdminStatusMoneyBuilder? maximumOrder) =>
      _$this._maximumOrder = maximumOrder;

  AdminRestaurantMaximumOrderDtoBuilder() {
    AdminRestaurantMaximumOrderDto._defaults(this);
  }

  AdminRestaurantMaximumOrderDtoBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _maximumOrder = $v.maximumOrder?.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AdminRestaurantMaximumOrderDto other) {
    _$v = other as _$AdminRestaurantMaximumOrderDto;
  }

  @override
  void update(void Function(AdminRestaurantMaximumOrderDtoBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  AdminRestaurantMaximumOrderDto build() => _build();

  _$AdminRestaurantMaximumOrderDto _build() {
    _$AdminRestaurantMaximumOrderDto _$result;
    try {
      _$result =
          _$v ??
          _$AdminRestaurantMaximumOrderDto._(
            maximumOrder: _maximumOrder?.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'maximumOrder';
        _maximumOrder?.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'AdminRestaurantMaximumOrderDto',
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
