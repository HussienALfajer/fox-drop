//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'admin_category_dto_output.g.dart';

/// AdminCategoryDtoOutput
///
/// Properties:
/// * [id]
/// * [name]
/// * [imageKey] - Its key in public-media, shown through /media/ (architecture §5.8); null without one.
/// * [drawing] - The customer app's drawing for it, such as shawarma; null without one, when its image shows. Not an enum: a later server may answer a code this client does not know.
/// * [active] - False once removed: off the cards and the list, kept on its restaurants.
@BuiltValue()
abstract class AdminCategoryDtoOutput
    implements Built<AdminCategoryDtoOutput, AdminCategoryDtoOutputBuilder> {
  @BuiltValueField(wireName: r'id')
  String get id;

  @BuiltValueField(wireName: r'name')
  String get name;

  /// Its key in public-media, shown through /media/ (architecture §5.8); null without one.
  @BuiltValueField(wireName: r'imageKey')
  String? get imageKey;

  /// The customer app's drawing for it, such as shawarma; null without one, when its image shows. Not an enum: a later server may answer a code this client does not know.
  @BuiltValueField(wireName: r'drawing')
  String? get drawing;

  /// False once removed: off the cards and the list, kept on its restaurants.
  @BuiltValueField(wireName: r'active')
  bool get active;

  AdminCategoryDtoOutput._();

  factory AdminCategoryDtoOutput([
    void updates(AdminCategoryDtoOutputBuilder b),
  ]) = _$AdminCategoryDtoOutput;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(AdminCategoryDtoOutputBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<AdminCategoryDtoOutput> get serializer =>
      _$AdminCategoryDtoOutputSerializer();
}

class _$AdminCategoryDtoOutputSerializer
    implements PrimitiveSerializer<AdminCategoryDtoOutput> {
  @override
  final Iterable<Type> types = const [
    AdminCategoryDtoOutput,
    _$AdminCategoryDtoOutput,
  ];

  @override
  final String wireName = r'AdminCategoryDtoOutput';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    AdminCategoryDtoOutput object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'id';
    yield serializers.serialize(
      object.id,
      specifiedType: const FullType(String),
    );
    yield r'name';
    yield serializers.serialize(
      object.name,
      specifiedType: const FullType(String),
    );
    yield r'imageKey';
    yield object.imageKey == null
        ? null
        : serializers.serialize(
            object.imageKey,
            specifiedType: const FullType.nullable(String),
          );
    yield r'drawing';
    yield object.drawing == null
        ? null
        : serializers.serialize(
            object.drawing,
            specifiedType: const FullType.nullable(String),
          );
    yield r'active';
    yield serializers.serialize(
      object.active,
      specifiedType: const FullType(bool),
    );
  }

  @override
  Object serialize(
    Serializers serializers,
    AdminCategoryDtoOutput object, {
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
    required AdminCategoryDtoOutputBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'id':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType(String),
                  )
                  as String;
          result.id = valueDes;
          break;
        case r'name':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType(String),
                  )
                  as String;
          result.name = valueDes;
          break;
        case r'imageKey':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType.nullable(String),
                  )
                  as String?;
          if (valueDes == null) continue;
          result.imageKey = valueDes;
          break;
        case r'drawing':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType.nullable(String),
                  )
                  as String?;
          if (valueDes == null) continue;
          result.drawing = valueDes;
          break;
        case r'active':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType(bool),
                  )
                  as bool;
          result.active = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  AdminCategoryDtoOutput deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = AdminCategoryDtoOutputBuilder();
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
