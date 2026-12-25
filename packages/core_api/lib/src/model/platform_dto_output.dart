//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:core_api/src/model/platform_dto_output_hours.dart';
import 'package:built_collection/built_collection.dart';
import 'package:built_value/built_value.dart';
import 'package:built_value/serializer.dart';

part 'platform_dto_output.g.dart';

/// PlatformDtoOutput
///
/// Properties:
/// * [updateNeed] - required: below the min_version setting of the app, the blocking update screen; suggested: below its latest_version, a dismissible banner.
/// * [minVersion] - The min_version setting of the app, when set: the version the update screen names.
/// * [updateMessage] - The update_message setting of the app, when set.
/// * [maintenance] - The maintenance setting of the app: the blocking maintenance screen.
/// * [maintenanceMessage] - The maintenance message, when set.
/// * [maintenanceReturnsAt] - When maintenance is expected to end, while maintenance is on and the time is still ahead.
/// * [hours]
/// * [phoneDefaultCountry] - The customer app only, given a point: the country the sign-in's phone field starts with, when the point's city sets one (CU §5.2 item 1).
@BuiltValue()
abstract class PlatformDtoOutput
    implements Built<PlatformDtoOutput, PlatformDtoOutputBuilder> {
  /// required: below the min_version setting of the app, the blocking update screen; suggested: below its latest_version, a dismissible banner.
  @BuiltValueField(wireName: r'updateNeed')
  PlatformDtoOutputUpdateNeedEnum get updateNeed;
  // enum updateNeedEnum {  required,  suggested,  none,  };

  /// The min_version setting of the app, when set: the version the update screen names.
  @BuiltValueField(wireName: r'minVersion')
  String? get minVersion;

  /// The update_message setting of the app, when set.
  @BuiltValueField(wireName: r'updateMessage')
  String? get updateMessage;

  /// The maintenance setting of the app: the blocking maintenance screen.
  @BuiltValueField(wireName: r'maintenance')
  bool get maintenance;

  /// The maintenance message, when set.
  @BuiltValueField(wireName: r'maintenanceMessage')
  String? get maintenanceMessage;

  /// When maintenance is expected to end, while maintenance is on and the time is still ahead.
  @BuiltValueField(wireName: r'maintenanceReturnsAt')
  DateTime? get maintenanceReturnsAt;

  @BuiltValueField(wireName: r'hours')
  PlatformDtoOutputHours? get hours;

  /// The customer app only, given a point: the country the sign-in's phone field starts with, when the point's city sets one (CU §5.2 item 1).
  @BuiltValueField(wireName: r'phoneDefaultCountry')
  PlatformDtoOutputPhoneDefaultCountryEnum? get phoneDefaultCountry;
  // enum phoneDefaultCountryEnum {  SY,  TR,  };

  PlatformDtoOutput._();

  factory PlatformDtoOutput([void updates(PlatformDtoOutputBuilder b)]) =
      _$PlatformDtoOutput;

  @BuiltValueHook(initializeBuilder: true)
  static void _defaults(PlatformDtoOutputBuilder b) => b;

  @BuiltValueSerializer(custom: true)
  static Serializer<PlatformDtoOutput> get serializer =>
      _$PlatformDtoOutputSerializer();
}

class _$PlatformDtoOutputSerializer
    implements PrimitiveSerializer<PlatformDtoOutput> {
  @override
  final Iterable<Type> types = const [PlatformDtoOutput, _$PlatformDtoOutput];

  @override
  final String wireName = r'PlatformDtoOutput';

  Iterable<Object?> _serializeProperties(
    Serializers serializers,
    PlatformDtoOutput object, {
    FullType specifiedType = FullType.unspecified,
  }) sync* {
    yield r'updateNeed';
    yield serializers.serialize(
      object.updateNeed,
      specifiedType: const FullType(PlatformDtoOutputUpdateNeedEnum),
    );
    if (object.minVersion != null) {
      yield r'minVersion';
      yield serializers.serialize(
        object.minVersion,
        specifiedType: const FullType(String),
      );
    }
    if (object.updateMessage != null) {
      yield r'updateMessage';
      yield serializers.serialize(
        object.updateMessage,
        specifiedType: const FullType(String),
      );
    }
    yield r'maintenance';
    yield serializers.serialize(
      object.maintenance,
      specifiedType: const FullType(bool),
    );
    if (object.maintenanceMessage != null) {
      yield r'maintenanceMessage';
      yield serializers.serialize(
        object.maintenanceMessage,
        specifiedType: const FullType(String),
      );
    }
    if (object.maintenanceReturnsAt != null) {
      yield r'maintenanceReturnsAt';
      yield serializers.serialize(
        object.maintenanceReturnsAt,
        specifiedType: const FullType(DateTime),
      );
    }
    if (object.hours != null) {
      yield r'hours';
      yield serializers.serialize(
        object.hours,
        specifiedType: const FullType(PlatformDtoOutputHours),
      );
    }
    if (object.phoneDefaultCountry != null) {
      yield r'phoneDefaultCountry';
      yield serializers.serialize(
        object.phoneDefaultCountry,
        specifiedType: const FullType(PlatformDtoOutputPhoneDefaultCountryEnum),
      );
    }
  }

  @override
  Object serialize(
    Serializers serializers,
    PlatformDtoOutput object, {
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
    required PlatformDtoOutputBuilder result,
    required List<Object?> unhandled,
  }) {
    for (var i = 0; i < serializedList.length; i += 2) {
      final key = serializedList[i] as String;
      final value = serializedList[i + 1];
      switch (key) {
        case r'updateNeed':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType(
                      PlatformDtoOutputUpdateNeedEnum,
                    ),
                  )
                  as PlatformDtoOutputUpdateNeedEnum;
          result.updateNeed = valueDes;
          break;
        case r'minVersion':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType.nullable(String),
                  )
                  as String?;
          if (valueDes == null) continue;
          result.minVersion = valueDes;
          break;
        case r'updateMessage':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType.nullable(String),
                  )
                  as String?;
          if (valueDes == null) continue;
          result.updateMessage = valueDes;
          break;
        case r'maintenance':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType(bool),
                  )
                  as bool;
          result.maintenance = valueDes;
          break;
        case r'maintenanceMessage':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType.nullable(String),
                  )
                  as String?;
          if (valueDes == null) continue;
          result.maintenanceMessage = valueDes;
          break;
        case r'maintenanceReturnsAt':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType.nullable(DateTime),
                  )
                  as DateTime?;
          if (valueDes == null) continue;
          result.maintenanceReturnsAt = valueDes;
          break;
        case r'hours':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType.nullable(
                      PlatformDtoOutputHours,
                    ),
                  )
                  as PlatformDtoOutputHours?;
          if (valueDes == null) continue;
          result.hours.replace(valueDes);
          break;
        case r'phoneDefaultCountry':
          final valueDes =
              serializers.deserialize(
                    value,
                    specifiedType: const FullType.nullable(
                      PlatformDtoOutputPhoneDefaultCountryEnum,
                    ),
                  )
                  as PlatformDtoOutputPhoneDefaultCountryEnum?;
          if (valueDes == null) continue;
          result.phoneDefaultCountry = valueDes;
          break;
        default:
          unhandled.add(key);
          unhandled.add(value);
          break;
      }
    }
  }

  @override
  PlatformDtoOutput deserialize(
    Serializers serializers,
    Object serialized, {
    FullType specifiedType = FullType.unspecified,
  }) {
    final result = PlatformDtoOutputBuilder();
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

/// required: below the min_version setting of the app, the blocking update screen; suggested: below its latest_version, a dismissible banner.
class PlatformDtoOutputUpdateNeedEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'required')
  static const PlatformDtoOutputUpdateNeedEnum required_ =
      _$platformDtoOutputUpdateNeedEnum_required_;
  @BuiltValueEnumConst(wireName: r'suggested')
  static const PlatformDtoOutputUpdateNeedEnum suggested =
      _$platformDtoOutputUpdateNeedEnum_suggested;
  @BuiltValueEnumConst(wireName: r'none')
  static const PlatformDtoOutputUpdateNeedEnum none =
      _$platformDtoOutputUpdateNeedEnum_none;

  static Serializer<PlatformDtoOutputUpdateNeedEnum> get serializer =>
      _$platformDtoOutputUpdateNeedEnumSerializer;

  const PlatformDtoOutputUpdateNeedEnum._(String name) : super(name);

  static BuiltSet<PlatformDtoOutputUpdateNeedEnum> get values =>
      _$platformDtoOutputUpdateNeedEnumValues;
  static PlatformDtoOutputUpdateNeedEnum valueOf(String name) =>
      _$platformDtoOutputUpdateNeedEnumValueOf(name);
}

/// The customer app only, given a point: the country the sign-in's phone field starts with, when the point's city sets one (CU §5.2 item 1).
class PlatformDtoOutputPhoneDefaultCountryEnum extends EnumClass {
  @BuiltValueEnumConst(wireName: r'SY')
  static const PlatformDtoOutputPhoneDefaultCountryEnum SY =
      _$platformDtoOutputPhoneDefaultCountryEnum_SY;
  @BuiltValueEnumConst(wireName: r'TR')
  static const PlatformDtoOutputPhoneDefaultCountryEnum TR =
      _$platformDtoOutputPhoneDefaultCountryEnum_TR;

  static Serializer<PlatformDtoOutputPhoneDefaultCountryEnum> get serializer =>
      _$platformDtoOutputPhoneDefaultCountryEnumSerializer;

  const PlatformDtoOutputPhoneDefaultCountryEnum._(String name) : super(name);

  static BuiltSet<PlatformDtoOutputPhoneDefaultCountryEnum> get values =>
      _$platformDtoOutputPhoneDefaultCountryEnumValues;
  static PlatformDtoOutputPhoneDefaultCountryEnum valueOf(String name) =>
      _$platformDtoOutputPhoneDefaultCountryEnumValueOf(name);
}
