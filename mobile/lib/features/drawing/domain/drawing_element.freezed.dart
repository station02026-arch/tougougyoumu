// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'drawing_element.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

DrawingElement _$DrawingElementFromJson(Map<String, dynamic> json) {
  return _DrawingElement.fromJson(json);
}

/// @nodoc
mixin _$DrawingElement {
  String get id => throw _privateConstructorUsedError;
  String get type =>
      throw _privateConstructorUsedError; // 'pipe', 'elbow', 'tee', etc.
  double get x => throw _privateConstructorUsedError;
  double get y => throw _privateConstructorUsedError;
  double get rotation => throw _privateConstructorUsedError;
  Map<String, dynamic> get properties => throw _privateConstructorUsedError;
  int? get materialMasterId =>
      throw _privateConstructorUsedError; // Link to source material for BOM/Pricing
  bool get isExisting =>
      throw _privateConstructorUsedError; // New: Existing pipe support
  double? get labelX => throw _privateConstructorUsedError; // Label Offset X
  double? get labelY => throw _privateConstructorUsedError; // Label Offset Y
  String? get labelText => throw _privateConstructorUsedError;

  /// Serializes this DrawingElement to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of DrawingElement
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $DrawingElementCopyWith<DrawingElement> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DrawingElementCopyWith<$Res> {
  factory $DrawingElementCopyWith(
    DrawingElement value,
    $Res Function(DrawingElement) then,
  ) = _$DrawingElementCopyWithImpl<$Res, DrawingElement>;
  @useResult
  $Res call({
    String id,
    String type,
    double x,
    double y,
    double rotation,
    Map<String, dynamic> properties,
    int? materialMasterId,
    bool isExisting,
    double? labelX,
    double? labelY,
    String? labelText,
  });
}

/// @nodoc
class _$DrawingElementCopyWithImpl<$Res, $Val extends DrawingElement>
    implements $DrawingElementCopyWith<$Res> {
  _$DrawingElementCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of DrawingElement
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? type = null,
    Object? x = null,
    Object? y = null,
    Object? rotation = null,
    Object? properties = null,
    Object? materialMasterId = freezed,
    Object? isExisting = null,
    Object? labelX = freezed,
    Object? labelY = freezed,
    Object? labelText = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            type: null == type
                ? _value.type
                : type // ignore: cast_nullable_to_non_nullable
                      as String,
            x: null == x
                ? _value.x
                : x // ignore: cast_nullable_to_non_nullable
                      as double,
            y: null == y
                ? _value.y
                : y // ignore: cast_nullable_to_non_nullable
                      as double,
            rotation: null == rotation
                ? _value.rotation
                : rotation // ignore: cast_nullable_to_non_nullable
                      as double,
            properties: null == properties
                ? _value.properties
                : properties // ignore: cast_nullable_to_non_nullable
                      as Map<String, dynamic>,
            materialMasterId: freezed == materialMasterId
                ? _value.materialMasterId
                : materialMasterId // ignore: cast_nullable_to_non_nullable
                      as int?,
            isExisting: null == isExisting
                ? _value.isExisting
                : isExisting // ignore: cast_nullable_to_non_nullable
                      as bool,
            labelX: freezed == labelX
                ? _value.labelX
                : labelX // ignore: cast_nullable_to_non_nullable
                      as double?,
            labelY: freezed == labelY
                ? _value.labelY
                : labelY // ignore: cast_nullable_to_non_nullable
                      as double?,
            labelText: freezed == labelText
                ? _value.labelText
                : labelText // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$DrawingElementImplCopyWith<$Res>
    implements $DrawingElementCopyWith<$Res> {
  factory _$$DrawingElementImplCopyWith(
    _$DrawingElementImpl value,
    $Res Function(_$DrawingElementImpl) then,
  ) = __$$DrawingElementImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String type,
    double x,
    double y,
    double rotation,
    Map<String, dynamic> properties,
    int? materialMasterId,
    bool isExisting,
    double? labelX,
    double? labelY,
    String? labelText,
  });
}

/// @nodoc
class __$$DrawingElementImplCopyWithImpl<$Res>
    extends _$DrawingElementCopyWithImpl<$Res, _$DrawingElementImpl>
    implements _$$DrawingElementImplCopyWith<$Res> {
  __$$DrawingElementImplCopyWithImpl(
    _$DrawingElementImpl _value,
    $Res Function(_$DrawingElementImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of DrawingElement
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? type = null,
    Object? x = null,
    Object? y = null,
    Object? rotation = null,
    Object? properties = null,
    Object? materialMasterId = freezed,
    Object? isExisting = null,
    Object? labelX = freezed,
    Object? labelY = freezed,
    Object? labelText = freezed,
  }) {
    return _then(
      _$DrawingElementImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        type: null == type
            ? _value.type
            : type // ignore: cast_nullable_to_non_nullable
                  as String,
        x: null == x
            ? _value.x
            : x // ignore: cast_nullable_to_non_nullable
                  as double,
        y: null == y
            ? _value.y
            : y // ignore: cast_nullable_to_non_nullable
                  as double,
        rotation: null == rotation
            ? _value.rotation
            : rotation // ignore: cast_nullable_to_non_nullable
                  as double,
        properties: null == properties
            ? _value._properties
            : properties // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>,
        materialMasterId: freezed == materialMasterId
            ? _value.materialMasterId
            : materialMasterId // ignore: cast_nullable_to_non_nullable
                  as int?,
        isExisting: null == isExisting
            ? _value.isExisting
            : isExisting // ignore: cast_nullable_to_non_nullable
                  as bool,
        labelX: freezed == labelX
            ? _value.labelX
            : labelX // ignore: cast_nullable_to_non_nullable
                  as double?,
        labelY: freezed == labelY
            ? _value.labelY
            : labelY // ignore: cast_nullable_to_non_nullable
                  as double?,
        labelText: freezed == labelText
            ? _value.labelText
            : labelText // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$DrawingElementImpl implements _DrawingElement {
  const _$DrawingElementImpl({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    this.rotation = 0.0,
    final Map<String, dynamic> properties = const {},
    this.materialMasterId,
    this.isExisting = false,
    this.labelX,
    this.labelY,
    this.labelText,
  }) : _properties = properties;

  factory _$DrawingElementImpl.fromJson(Map<String, dynamic> json) =>
      _$$DrawingElementImplFromJson(json);

  @override
  final String id;
  @override
  final String type;
  // 'pipe', 'elbow', 'tee', etc.
  @override
  final double x;
  @override
  final double y;
  @override
  @JsonKey()
  final double rotation;
  final Map<String, dynamic> _properties;
  @override
  @JsonKey()
  Map<String, dynamic> get properties {
    if (_properties is EqualUnmodifiableMapView) return _properties;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_properties);
  }

  @override
  final int? materialMasterId;
  // Link to source material for BOM/Pricing
  @override
  @JsonKey()
  final bool isExisting;
  // New: Existing pipe support
  @override
  final double? labelX;
  // Label Offset X
  @override
  final double? labelY;
  // Label Offset Y
  @override
  final String? labelText;

  @override
  String toString() {
    return 'DrawingElement(id: $id, type: $type, x: $x, y: $y, rotation: $rotation, properties: $properties, materialMasterId: $materialMasterId, isExisting: $isExisting, labelX: $labelX, labelY: $labelY, labelText: $labelText)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DrawingElementImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.x, x) || other.x == x) &&
            (identical(other.y, y) || other.y == y) &&
            (identical(other.rotation, rotation) ||
                other.rotation == rotation) &&
            const DeepCollectionEquality().equals(
              other._properties,
              _properties,
            ) &&
            (identical(other.materialMasterId, materialMasterId) ||
                other.materialMasterId == materialMasterId) &&
            (identical(other.isExisting, isExisting) ||
                other.isExisting == isExisting) &&
            (identical(other.labelX, labelX) || other.labelX == labelX) &&
            (identical(other.labelY, labelY) || other.labelY == labelY) &&
            (identical(other.labelText, labelText) ||
                other.labelText == labelText));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    type,
    x,
    y,
    rotation,
    const DeepCollectionEquality().hash(_properties),
    materialMasterId,
    isExisting,
    labelX,
    labelY,
    labelText,
  );

  /// Create a copy of DrawingElement
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DrawingElementImplCopyWith<_$DrawingElementImpl> get copyWith =>
      __$$DrawingElementImplCopyWithImpl<_$DrawingElementImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$DrawingElementImplToJson(this);
  }
}

abstract class _DrawingElement implements DrawingElement {
  const factory _DrawingElement({
    required final String id,
    required final String type,
    required final double x,
    required final double y,
    final double rotation,
    final Map<String, dynamic> properties,
    final int? materialMasterId,
    final bool isExisting,
    final double? labelX,
    final double? labelY,
    final String? labelText,
  }) = _$DrawingElementImpl;

  factory _DrawingElement.fromJson(Map<String, dynamic> json) =
      _$DrawingElementImpl.fromJson;

  @override
  String get id;
  @override
  String get type; // 'pipe', 'elbow', 'tee', etc.
  @override
  double get x;
  @override
  double get y;
  @override
  double get rotation;
  @override
  Map<String, dynamic> get properties;
  @override
  int? get materialMasterId; // Link to source material for BOM/Pricing
  @override
  bool get isExisting; // New: Existing pipe support
  @override
  double? get labelX; // Label Offset X
  @override
  double? get labelY; // Label Offset Y
  @override
  String? get labelText;

  /// Create a copy of DrawingElement
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DrawingElementImplCopyWith<_$DrawingElementImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
