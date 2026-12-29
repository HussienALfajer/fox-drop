//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:core_api/src/model/admin_status_money_output.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'admin_restaurant_status_dto_output_maximum_order.g.dart';

/// The largest items value of one order, before discounts (AP D29).
///
/// Properties:
/// * [own] - The restaurant’s own; null while the platform’s holds.
/// * [platform] - order.max_items_value; null for no maximum.
@BuiltValue()
abstract class AdminRestaurantStatusDtoOutputMaximumOrder
    implements
        Built<
          AdminRestaurantStatusDtoOutputMaximumOrder,
          AdminRestaurantStatusDtoOutputMaximumOrderBuilder
        > {
  /// The restaurant’s own; null while the platform’s holds.
  @BuiltValueField(wireName: r'own')
  AdminStatusMoneyOutput? get own;

  /// order.max_items_value; null for no maximum.
  @BuiltValueField(wireName: r'platform')
  AdminStatusMoneyOutput? get platform;

  AdminRestaurantStatusDtoOutputMaximumOrder._();

  factory AdminRestaurantStatusDtoOutputMaximumOrder([
    void updates(AdminRestaurantStatusDtoOutputMaximumOrderBuilder b),
  ]) = _$AdminRestaurantStatusDtoOutputMaximumOrder;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AdminRestaurantStatusDtoOutputMaximumOrderBuilder b) =>
      b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AdminRestaurantStatusDtoOutputMaximumOrder>
  get serializer => _$AdminRestaurantStatusDtoOutputMaximumOrderSerializer();
}

class _$AdminRestaurantStatusDtoOutputMaximumOrderSerializer
    implements PrimitiveSerializer<AdminRestaurantStatusDtoOutputMaximumOrder> {
  @override
  final Iterable<Type> types = const [
    AdminRestaurantStatusDtoOutputMaximumOrder,
    _$AdminRestaurantStatusDtoOutputMaximumOrder,
  ];

  @override
  final String wireName = r'AdminRestaurantStatusDtoOutputMaximumOrder';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AdminRestaurantStatusDtoOutputMaximumOrder object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'own';
    yield object.own == null
        ? null
        : serializers.serialize(
            object.own,
            specifiedType: const FullType.nullable(AdminStatusMoneyOutput),
          );
    yield r'platform';
    yield object.platform == null
        ? null
        : serializers.serialize(
            object.platform,
            specifiedType: const FullType.nullable(AdminStatusMoneyOutput),
          );
  }

  @override
  Object serialize(
    Serializers serializers,
    AdminRestaurantStatusDtoOutputMaximumOrder object, {
    FullType specifiedType = FullType.unspecified,
  }) {
    return _serializeProperties(
      serializers,
      object,
      specifiedType: specifiedType,
    ).toList();
  }

  void _deserializeProperties(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
    required List<Object?> serializedList,
    required AdminRestaurantStatusDtoOutputMaximumOrderBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'own':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType.nullable(
                      AdminStatusMoneyOutput,
                    ),
                  )
                  as AdminStatusMoneyOutput?;
          if (valueDes == null) continue;
          result.own.replace(valueDes);
          break;
        case r'platform':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType.nullable(
                      AdminStatusMoneyOutput,
                    ),
                  )
                  as AdminStatusMoneyOutput?;
          if (valueDes == null) continue;
          result.platform.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AdminRestaurantStatusDtoOutputMaximumOrder deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AdminRestaurantStatusDtoOutputMaximumOrderBuilder();
    final serializedList = (serialized as Iterable<Object?>).toList();
    final unhandled = <Object?>[];
    _deserializeProperties(
      serializers,
      serialized,
      specifiedType: specifiedType,
      serializedList: serializedList,
      unhandled: unhandled,
      result: result,
    );
    return result.build();
  }
}
