//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'customer_quote_dto_output_maximum_order.g.dart';

/// The restaurant’s own maximum or else the platform’s (AP D29); null for none.
///
/// Properties:
/// * [amount] - Integer minor units (AP §8.6).
/// * [currency]
/// * [exceeded]
/// * [excess] - «الحد الأعلى للطلب {الحد}. احذف أصنافاً بقيمة {المبلغ}.»
@BuiltValue()
abstract class CustomerQuoteDtoOutputMaximumOrder
    implements
        Built<
          CustomerQuoteDtoOutputMaximumOrder,
          CustomerQuoteDtoOutputMaximumOrderBuilder
        > {
  /// Integer minor units (AP §8.6).
  @BuiltValueField(wireName: r'amount')
  String get amount;

  @BuiltValueField(wireName: r'currency')
  String get currency;

  @BuiltValueField(wireName: r'exceeded')
  bool get exceeded;

  /// «الحد الأعلى للطلب {الحد}. احذف أصنافاً بقيمة {المبلغ}.»
  @BuiltValueField(wireName: r'excess')
  String get excess;

  CustomerQuoteDtoOutputMaximumOrder._();

  factory CustomerQuoteDtoOutputMaximumOrder([
    void updates(CustomerQuoteDtoOutputMaximumOrderBuilder b),
  ]) = _$CustomerQuoteDtoOutputMaximumOrder;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(CustomerQuoteDtoOutputMaximumOrderBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<CustomerQuoteDtoOutputMaximumOrder> get serializer =>
      _$CustomerQuoteDtoOutputMaximumOrderSerializer();
}

class _$CustomerQuoteDtoOutputMaximumOrderSerializer
    implements PrimitiveSerializer<CustomerQuoteDtoOutputMaximumOrder> {
  @override
  final Iterable<Type> types = const [
    CustomerQuoteDtoOutputMaximumOrder,
    _$CustomerQuoteDtoOutputMaximumOrder,
  ];

  @override
  final String wireName = r'CustomerQuoteDtoOutputMaximumOrder';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    CustomerQuoteDtoOutputMaximumOrder object, {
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
    yield r'exceeded';
    yield serializers.serialize(
      object.exceeded,
      specifiedType: const FullType(bool),
    );
    yield r'excess';
    yield serializers.serialize(
      object.excess,
      specifiedType: const FullType(String),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    CustomerQuoteDtoOutputMaximumOrder object, {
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
    required CustomerQuoteDtoOutputMaximumOrderBuilder result,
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
        case r'exceeded':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType(bool),
                  )
                  as bool;
          result.exceeded = valueDes;
          break;
        case r'excess':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType(String),
                  )
                  as String;
          result.excess = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  CustomerQuoteDtoOutputMaximumOrder deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = CustomerQuoteDtoOutputMaximumOrderBuilder();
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
