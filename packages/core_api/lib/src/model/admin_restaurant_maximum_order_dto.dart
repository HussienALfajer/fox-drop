//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:core_api/src/model/admin_status_money.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'admin_restaurant_maximum_order_dto.g.dart';

/// AdminRestaurantMaximumOrderDto
///
/// Properties:
/// * [maximumOrder] - Above 0, in the city’s base currency and not under the minimum order; null returns to the platform’s (AP D29).
@BuiltValue()
abstract class AdminRestaurantMaximumOrderDto
    implements
        Built<
          AdminRestaurantMaximumOrderDto,
          AdminRestaurantMaximumOrderDtoBuilder
        > {
  /// Above 0, in the city’s base currency and not under the minimum order; null returns to the platform’s (AP D29).
  @BuiltValueField(wireName: r'maximumOrder')
  AdminStatusMoney? get maximumOrder;

  AdminRestaurantMaximumOrderDto._();

  factory AdminRestaurantMaximumOrderDto([
    void updates(AdminRestaurantMaximumOrderDtoBuilder b),
  ]) = _$AdminRestaurantMaximumOrderDto;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AdminRestaurantMaximumOrderDtoBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AdminRestaurantMaximumOrderDto> get serializer =>
      _$AdminRestaurantMaximumOrderDtoSerializer();
}

class _$AdminRestaurantMaximumOrderDtoSerializer
    implements PrimitiveSerializer<AdminRestaurantMaximumOrderDto> {
  @override
  final Iterable<Type> types = const [
    AdminRestaurantMaximumOrderDto,
    _$AdminRestaurantMaximumOrderDto,
  ];

  @override
  final String wireName = r'AdminRestaurantMaximumOrderDto';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AdminRestaurantMaximumOrderDto object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'maximumOrder';
    yield object.maximumOrder == null
        ? null
        : serializers.serialize(
            object.maximumOrder,
            specifiedType: const FullType.nullable(AdminStatusMoney),
          );
  }

  @override
  Object serialize(
    Serializers serializers,
    AdminRestaurantMaximumOrderDto object, {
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
    required AdminRestaurantMaximumOrderDtoBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'maximumOrder':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType.nullable(AdminStatusMoney),
                  )
                  as AdminStatusMoney?;
          if (valueDes == null) continue;
          result.maximumOrder.replace(valueDes);
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AdminRestaurantMaximumOrderDto deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AdminRestaurantMaximumOrderDtoBuilder();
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
