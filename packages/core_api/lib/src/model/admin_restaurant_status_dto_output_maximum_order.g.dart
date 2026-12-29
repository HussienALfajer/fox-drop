// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_restaurant_status_dto_output_maximum_order.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$AdminRestaurantStatusDtoOutputMaximumOrder
    extends AdminRestaurantStatusDtoOutputMaximumOrder {
  @override
  final AdminStatusMoneyOutput? own;
  @override
  final AdminStatusMoneyOutput? platform;

  factory _$AdminRestaurantStatusDtoOutputMaximumOrder([
    void Function(AdminRestaurantStatusDtoOutputMaximumOrderBuilder)? updates,
  ]) => (AdminRestaurantStatusDtoOutputMaximumOrderBuilder()..update(updates))
      ._build();

  _$AdminRestaurantStatusDtoOutputMaximumOrder._({this.own, this.platform})
    : super._();
  @override
  AdminRestaurantStatusDtoOutputMaximumOrder rebuild(
    void Function(AdminRestaurantStatusDtoOutputMaximumOrderBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  AdminRestaurantStatusDtoOutputMaximumOrderBuilder toBuilder() =>
      AdminRestaurantStatusDtoOutputMaximumOrderBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is AdminRestaurantStatusDtoOutputMaximumOrder &&
        own == other.own &&
        platform == other.platform;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, own.hashCode);
    _$hash = $jc(_$hash, platform.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(
            r'AdminRestaurantStatusDtoOutputMaximumOrder',
          )
          ..add('own', own)
          ..add('platform', platform))
        .toString();
  }
}

class AdminRestaurantStatusDtoOutputMaximumOrderBuilder
    implements
        Builder<
          AdminRestaurantStatusDtoOutputMaximumOrder,
          AdminRestaurantStatusDtoOutputMaximumOrderBuilder
        > {
  _$AdminRestaurantStatusDtoOutputMaximumOrder? _$v;

  AdminStatusMoneyOutputBuilder? _own;
  AdminStatusMoneyOutputBuilder get own =>
      _$this._own ??= AdminStatusMoneyOutputBuilder();
  set own(AdminStatusMoneyOutputBuilder? own) => _$this._own = own;

  AdminStatusMoneyOutputBuilder? _platform;
  AdminStatusMoneyOutputBuilder get platform =>
      _$this._platform ??= AdminStatusMoneyOutputBuilder();
  set platform(AdminStatusMoneyOutputBuilder? platform) =>
      _$this._platform = platform;

  AdminRestaurantStatusDtoOutputMaximumOrderBuilder() {
    AdminRestaurantStatusDtoOutputMaximumOrder._defaults(this);
  }

  AdminRestaurantStatusDtoOutputMaximumOrderBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _own = $v.own?.toBuilder();
      _platform = $v.platform?.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(AdminRestaurantStatusDtoOutputMaximumOrder other) {
    _$v = other as _$AdminRestaurantStatusDtoOutputMaximumOrder;
  }

  @override
  void update(
    void Function(AdminRestaurantStatusDtoOutputMaximumOrderBuilder)? updates,
  ) {
    if (updates != null) updates(this);
  }

  @override
  AdminRestaurantStatusDtoOutputMaximumOrder build() => _build();

  _$AdminRestaurantStatusDtoOutputMaximumOrder _build() {
    _$AdminRestaurantStatusDtoOutputMaximumOrder _$result;
    try {
      _$result =
          _$v ??
          _$AdminRestaurantStatusDtoOutputMaximumOrder._(
            own: _own?.build(),
            platform: _platform?.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'own';
        _own?.build();
        _$failedField = 'platform';
        _platform?.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'AdminRestaurantStatusDtoOutputMaximumOrder',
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
