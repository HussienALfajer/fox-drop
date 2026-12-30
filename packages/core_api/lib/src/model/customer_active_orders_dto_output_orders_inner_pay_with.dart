//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'customer_active_orders_dto_output_orders_inner_pay_with.g.dart';

/// What the customer will have in hand, and the change to bring (CU §10.5, CA §9.5). Null when not said, when it no longer covers what is due, when nothing is due, and once operations set another outcome.
///
/// Properties:
/// * [amount] - Integer minor units (AP §8.6).
/// * [currency]
/// * [change] - The amount less what is due, by the order's own rates; 0 when exact.
@BuiltValue()
abstract class CustomerActiveOrdersDtoOutputOrdersInnerPayWith
    implements
        Built<
          CustomerActiveOrdersDtoOutputOrdersInnerPayWith,
          CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder
        > {
  /// Integer minor units (AP §8.6).
  @BuiltValueField(wireName: r'amount')
  String get amount;

  @BuiltValueField(wireName: r'currency')
  String get currency;

  /// The amount less what is due, by the order's own rates; 0 when exact.
  @BuiltValueField(wireName: r'change')
  String get change;

  CustomerActiveOrdersDtoOutputOrdersInnerPayWith._();

  factory CustomerActiveOrdersDtoOutputOrdersInnerPayWith([
    void updates(CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder b),
  ]) = _$CustomerActiveOrdersDtoOutputOrdersInnerPayWith;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(
    CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder b,
  ) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CustomerActiveOrdersDtoOutputOrdersInnerPayWith>
  get serializer =>
      _$CustomerActiveOrdersDtoOutputOrdersInnerPayWithSerializer();
}

class _$CustomerActiveOrdersDtoOutputOrdersInnerPayWithSerializer
    implements
        PrimitiveSerializer<CustomerActiveOrdersDtoOutputOrdersInnerPayWith> {
  @override
  final Iterable<Type> types = const [
    CustomerActiveOrdersDtoOutputOrdersInnerPayWith,
    _$CustomerActiveOrdersDtoOutputOrdersInnerPayWith,
  ];

  @override
  final String wireName = r'CustomerActiveOrdersDtoOutputOrdersInnerPayWith';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CustomerActiveOrdersDtoOutputOrdersInnerPayWith object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'amount';
    yield serializers.serialize(
      object.amount,
      specifiedType: const FullType(String),
    );
    yield r'currency';
    yield serializers.serialize(
      object.currency,
      specifiedType: const FullType(String),
    );
    yield r'change';
    yield serializers.serialize(
      object.change,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    CustomerActiveOrdersDtoOutputOrdersInnerPayWith object, {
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
    required CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'amount':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType(String),
                  )
                  as String;
          result.amount = valueDes;
          break;
        case r'currency':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType(String),
                  )
                  as String;
          result.currency = valueDes;
          break;
        case r'change':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType(String),
                  )
                  as String;
          result.change = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CustomerActiveOrdersDtoOutputOrdersInnerPayWith deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CustomerActiveOrdersDtoOutputOrdersInnerPayWithBuilder();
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
