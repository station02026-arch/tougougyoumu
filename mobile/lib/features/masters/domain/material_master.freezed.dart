// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'material_master.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

MaterialMaster _$MaterialMasterFromJson(Map<String, dynamic> json) {
  return _MaterialMaster.fromJson(json);
}

/// @nodoc
mixin _$MaterialMaster {
  int get id => throw _privateConstructorUsedError;
  String get category => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get size => throw _privateConstructorUsedError;
  @JsonKey(name: 'unit_price')
  int get unitPrice => throw _privateConstructorUsedError;
  @JsonKey(name: 'drawing_master_id')
  int? get drawingMasterId => throw _privateConstructorUsedError;
  @JsonKey(name: 'display_name')
  String? get displayName => throw _privateConstructorUsedError; // Button Label Override
  @JsonKey(name: 'connection_type')
  String? get connectionType => throw _privateConstructorUsedError;
  @JsonKey(name: 'connection_rules')
  Map<String, dynamic> get connectionRules =>
      throw _privateConstructorUsedError;
  @JsonKey(name: 'shape_data')
  Map<String, dynamic> get shapeData => throw _privateConstructorUsedError;
  @JsonKey(name: 'menu_group_id')
  int? get menuGroupId => throw _privateConstructorUsedError;
  @JsonKey(name: 'menu_group_name')
  String? get menuGroupName => throw _privateConstructorUsedError;
  @JsonKey(name: 'menu_group_icon')
  String? get menuGroupIcon => throw _privateConstructorUsedError;
  @JsonKey(name: 'group_sort_order')
  int get groupSortOrder => throw _privateConstructorUsedError;
  @JsonKey(name: 'row_index')
  int get rowIndex => throw _privateConstructorUsedError;

  /// Serializes this MaterialMaster to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of MaterialMaster
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MaterialMasterCopyWith<MaterialMaster> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MaterialMasterCopyWith<$Res> {
  factory $MaterialMasterCopyWith(
    MaterialMaster value,
    $Res Function(MaterialMaster) then,
  ) = _$MaterialMasterCopyWithImpl<$Res, MaterialMaster>;
  @useResult
  $Res call({
    int id,
    String category,
    String name,
    String size,
    @JsonKey(name: 'unit_price') int unitPrice,
    @JsonKey(name: 'drawing_master_id') int? drawingMasterId,
    @JsonKey(name: 'display_name') String? displayName,
    @JsonKey(name: 'connection_type') String? connectionType,
    @JsonKey(name: 'connection_rules') Map<String, dynamic> connectionRules,
    @JsonKey(name: 'shape_data') Map<String, dynamic> shapeData,
    @JsonKey(name: 'menu_group_id') int? menuGroupId,
    @JsonKey(name: 'menu_group_name') String? menuGroupName,
    @JsonKey(name: 'menu_group_icon') String? menuGroupIcon,
    @JsonKey(name: 'group_sort_order') int groupSortOrder,
    @JsonKey(name: 'row_index') int rowIndex,
  });
}

/// @nodoc
class _$MaterialMasterCopyWithImpl<$Res, $Val extends MaterialMaster>
    implements $MaterialMasterCopyWith<$Res> {
  _$MaterialMasterCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of MaterialMaster
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? category = null,
    Object? name = null,
    Object? size = null,
    Object? unitPrice = null,
    Object? drawingMasterId = freezed,
    Object? displayName = freezed,
    Object? connectionType = freezed,
    Object? connectionRules = null,
    Object? shapeData = null,
    Object? menuGroupId = freezed,
    Object? menuGroupName = freezed,
    Object? menuGroupIcon = freezed,
    Object? groupSortOrder = null,
    Object? rowIndex = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as int,
            category: null == category
                ? _value.category
                : category // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            size: null == size
                ? _value.size
                : size // ignore: cast_nullable_to_non_nullable
                      as String,
            unitPrice: null == unitPrice
                ? _value.unitPrice
                : unitPrice // ignore: cast_nullable_to_non_nullable
                      as int,
            drawingMasterId: freezed == drawingMasterId
                ? _value.drawingMasterId
                : drawingMasterId // ignore: cast_nullable_to_non_nullable
                      as int?,
            displayName: freezed == displayName
                ? _value.displayName
                : displayName // ignore: cast_nullable_to_non_nullable
                      as String?,
            connectionType: freezed == connectionType
                ? _value.connectionType
                : connectionType // ignore: cast_nullable_to_non_nullable
                      as String?,
            connectionRules: null == connectionRules
                ? _value.connectionRules
                : connectionRules // ignore: cast_nullable_to_non_nullable
                      as Map<String, dynamic>,
            shapeData: null == shapeData
                ? _value.shapeData
                : shapeData // ignore: cast_nullable_to_non_nullable
                      as Map<String, dynamic>,
            menuGroupId: freezed == menuGroupId
                ? _value.menuGroupId
                : menuGroupId // ignore: cast_nullable_to_non_nullable
                      as int?,
            menuGroupName: freezed == menuGroupName
                ? _value.menuGroupName
                : menuGroupName // ignore: cast_nullable_to_non_nullable
                      as String?,
            menuGroupIcon: freezed == menuGroupIcon
                ? _value.menuGroupIcon
                : menuGroupIcon // ignore: cast_nullable_to_non_nullable
                      as String?,
            groupSortOrder: null == groupSortOrder
                ? _value.groupSortOrder
                : groupSortOrder // ignore: cast_nullable_to_non_nullable
                      as int,
            rowIndex: null == rowIndex
                ? _value.rowIndex
                : rowIndex // ignore: cast_nullable_to_non_nullable
                      as int,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$MaterialMasterImplCopyWith<$Res>
    implements $MaterialMasterCopyWith<$Res> {
  factory _$$MaterialMasterImplCopyWith(
    _$MaterialMasterImpl value,
    $Res Function(_$MaterialMasterImpl) then,
  ) = __$$MaterialMasterImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    int id,
    String category,
    String name,
    String size,
    @JsonKey(name: 'unit_price') int unitPrice,
    @JsonKey(name: 'drawing_master_id') int? drawingMasterId,
    @JsonKey(name: 'display_name') String? displayName,
    @JsonKey(name: 'connection_type') String? connectionType,
    @JsonKey(name: 'connection_rules') Map<String, dynamic> connectionRules,
    @JsonKey(name: 'shape_data') Map<String, dynamic> shapeData,
    @JsonKey(name: 'menu_group_id') int? menuGroupId,
    @JsonKey(name: 'menu_group_name') String? menuGroupName,
    @JsonKey(name: 'menu_group_icon') String? menuGroupIcon,
    @JsonKey(name: 'group_sort_order') int groupSortOrder,
    @JsonKey(name: 'row_index') int rowIndex,
  });
}

/// @nodoc
class __$$MaterialMasterImplCopyWithImpl<$Res>
    extends _$MaterialMasterCopyWithImpl<$Res, _$MaterialMasterImpl>
    implements _$$MaterialMasterImplCopyWith<$Res> {
  __$$MaterialMasterImplCopyWithImpl(
    _$MaterialMasterImpl _value,
    $Res Function(_$MaterialMasterImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of MaterialMaster
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? category = null,
    Object? name = null,
    Object? size = null,
    Object? unitPrice = null,
    Object? drawingMasterId = freezed,
    Object? displayName = freezed,
    Object? connectionType = freezed,
    Object? connectionRules = null,
    Object? shapeData = null,
    Object? menuGroupId = freezed,
    Object? menuGroupName = freezed,
    Object? menuGroupIcon = freezed,
    Object? groupSortOrder = null,
    Object? rowIndex = null,
  }) {
    return _then(
      _$MaterialMasterImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        category: null == category
            ? _value.category
            : category // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        size: null == size
            ? _value.size
            : size // ignore: cast_nullable_to_non_nullable
                  as String,
        unitPrice: null == unitPrice
            ? _value.unitPrice
            : unitPrice // ignore: cast_nullable_to_non_nullable
                  as int,
        drawingMasterId: freezed == drawingMasterId
            ? _value.drawingMasterId
            : drawingMasterId // ignore: cast_nullable_to_non_nullable
                  as int?,
        displayName: freezed == displayName
            ? _value.displayName
            : displayName // ignore: cast_nullable_to_non_nullable
                  as String?,
        connectionType: freezed == connectionType
            ? _value.connectionType
            : connectionType // ignore: cast_nullable_to_non_nullable
                  as String?,
        connectionRules: null == connectionRules
            ? _value._connectionRules
            : connectionRules // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>,
        shapeData: null == shapeData
            ? _value._shapeData
            : shapeData // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>,
        menuGroupId: freezed == menuGroupId
            ? _value.menuGroupId
            : menuGroupId // ignore: cast_nullable_to_non_nullable
                  as int?,
        menuGroupName: freezed == menuGroupName
            ? _value.menuGroupName
            : menuGroupName // ignore: cast_nullable_to_non_nullable
                  as String?,
        menuGroupIcon: freezed == menuGroupIcon
            ? _value.menuGroupIcon
            : menuGroupIcon // ignore: cast_nullable_to_non_nullable
                  as String?,
        groupSortOrder: null == groupSortOrder
            ? _value.groupSortOrder
            : groupSortOrder // ignore: cast_nullable_to_non_nullable
                  as int,
        rowIndex: null == rowIndex
            ? _value.rowIndex
            : rowIndex // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$MaterialMasterImpl implements _MaterialMaster {
  const _$MaterialMasterImpl({
    required this.id,
    required this.category,
    required this.name,
    required this.size,
    @JsonKey(name: 'unit_price') this.unitPrice = 0,
    @JsonKey(name: 'drawing_master_id') this.drawingMasterId,
    @JsonKey(name: 'display_name') this.displayName,
    @JsonKey(name: 'connection_type') this.connectionType,
    @JsonKey(name: 'connection_rules')
    final Map<String, dynamic> connectionRules = const {},
    @JsonKey(name: 'shape_data')
    final Map<String, dynamic> shapeData = const {},
    @JsonKey(name: 'menu_group_id') this.menuGroupId,
    @JsonKey(name: 'menu_group_name') this.menuGroupName,
    @JsonKey(name: 'menu_group_icon') this.menuGroupIcon,
    @JsonKey(name: 'group_sort_order') this.groupSortOrder = 0,
    @JsonKey(name: 'row_index') this.rowIndex = 1,
  }) : _connectionRules = connectionRules,
       _shapeData = shapeData;

  factory _$MaterialMasterImpl.fromJson(Map<String, dynamic> json) =>
      _$$MaterialMasterImplFromJson(json);

  @override
  final int id;
  @override
  final String category;
  @override
  final String name;
  @override
  final String size;
  @override
  @JsonKey(name: 'unit_price')
  final int unitPrice;
  @override
  @JsonKey(name: 'drawing_master_id')
  final int? drawingMasterId;
  @override
  @JsonKey(name: 'display_name')
  final String? displayName;
  // Button Label Override
  @override
  @JsonKey(name: 'connection_type')
  final String? connectionType;
  final Map<String, dynamic> _connectionRules;
  @override
  @JsonKey(name: 'connection_rules')
  Map<String, dynamic> get connectionRules {
    if (_connectionRules is EqualUnmodifiableMapView) return _connectionRules;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_connectionRules);
  }

  final Map<String, dynamic> _shapeData;
  @override
  @JsonKey(name: 'shape_data')
  Map<String, dynamic> get shapeData {
    if (_shapeData is EqualUnmodifiableMapView) return _shapeData;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_shapeData);
  }

  @override
  @JsonKey(name: 'menu_group_id')
  final int? menuGroupId;
  @override
  @JsonKey(name: 'menu_group_name')
  final String? menuGroupName;
  @override
  @JsonKey(name: 'menu_group_icon')
  final String? menuGroupIcon;
  @override
  @JsonKey(name: 'group_sort_order')
  final int groupSortOrder;
  @override
  @JsonKey(name: 'row_index')
  final int rowIndex;

  @override
  String toString() {
    return 'MaterialMaster(id: $id, category: $category, name: $name, size: $size, unitPrice: $unitPrice, drawingMasterId: $drawingMasterId, displayName: $displayName, connectionType: $connectionType, connectionRules: $connectionRules, shapeData: $shapeData, menuGroupId: $menuGroupId, menuGroupName: $menuGroupName, menuGroupIcon: $menuGroupIcon, groupSortOrder: $groupSortOrder, rowIndex: $rowIndex)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MaterialMasterImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.category, category) ||
                other.category == category) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.size, size) || other.size == size) &&
            (identical(other.unitPrice, unitPrice) ||
                other.unitPrice == unitPrice) &&
            (identical(other.drawingMasterId, drawingMasterId) ||
                other.drawingMasterId == drawingMasterId) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.connectionType, connectionType) ||
                other.connectionType == connectionType) &&
            const DeepCollectionEquality().equals(
              other._connectionRules,
              _connectionRules,
            ) &&
            const DeepCollectionEquality().equals(
              other._shapeData,
              _shapeData,
            ) &&
            (identical(other.menuGroupId, menuGroupId) ||
                other.menuGroupId == menuGroupId) &&
            (identical(other.menuGroupName, menuGroupName) ||
                other.menuGroupName == menuGroupName) &&
            (identical(other.menuGroupIcon, menuGroupIcon) ||
                other.menuGroupIcon == menuGroupIcon) &&
            (identical(other.groupSortOrder, groupSortOrder) ||
                other.groupSortOrder == groupSortOrder) &&
            (identical(other.rowIndex, rowIndex) ||
                other.rowIndex == rowIndex));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    category,
    name,
    size,
    unitPrice,
    drawingMasterId,
    displayName,
    connectionType,
    const DeepCollectionEquality().hash(_connectionRules),
    const DeepCollectionEquality().hash(_shapeData),
    menuGroupId,
    menuGroupName,
    menuGroupIcon,
    groupSortOrder,
    rowIndex,
  );

  /// Create a copy of MaterialMaster
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MaterialMasterImplCopyWith<_$MaterialMasterImpl> get copyWith =>
      __$$MaterialMasterImplCopyWithImpl<_$MaterialMasterImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$MaterialMasterImplToJson(this);
  }
}

abstract class _MaterialMaster implements MaterialMaster {
  const factory _MaterialMaster({
    required final int id,
    required final String category,
    required final String name,
    required final String size,
    @JsonKey(name: 'unit_price') final int unitPrice,
    @JsonKey(name: 'drawing_master_id') final int? drawingMasterId,
    @JsonKey(name: 'display_name') final String? displayName,
    @JsonKey(name: 'connection_type') final String? connectionType,
    @JsonKey(name: 'connection_rules')
    final Map<String, dynamic> connectionRules,
    @JsonKey(name: 'shape_data') final Map<String, dynamic> shapeData,
    @JsonKey(name: 'menu_group_id') final int? menuGroupId,
    @JsonKey(name: 'menu_group_name') final String? menuGroupName,
    @JsonKey(name: 'menu_group_icon') final String? menuGroupIcon,
    @JsonKey(name: 'group_sort_order') final int groupSortOrder,
    @JsonKey(name: 'row_index') final int rowIndex,
  }) = _$MaterialMasterImpl;

  factory _MaterialMaster.fromJson(Map<String, dynamic> json) =
      _$MaterialMasterImpl.fromJson;

  @override
  int get id;
  @override
  String get category;
  @override
  String get name;
  @override
  String get size;
  @override
  @JsonKey(name: 'unit_price')
  int get unitPrice;
  @override
  @JsonKey(name: 'drawing_master_id')
  int? get drawingMasterId;
  @override
  @JsonKey(name: 'display_name')
  String? get displayName; // Button Label Override
  @override
  @JsonKey(name: 'connection_type')
  String? get connectionType;
  @override
  @JsonKey(name: 'connection_rules')
  Map<String, dynamic> get connectionRules;
  @override
  @JsonKey(name: 'shape_data')
  Map<String, dynamic> get shapeData;
  @override
  @JsonKey(name: 'menu_group_id')
  int? get menuGroupId;
  @override
  @JsonKey(name: 'menu_group_name')
  String? get menuGroupName;
  @override
  @JsonKey(name: 'menu_group_icon')
  String? get menuGroupIcon;
  @override
  @JsonKey(name: 'group_sort_order')
  int get groupSortOrder;
  @override
  @JsonKey(name: 'row_index')
  int get rowIndex;

  /// Create a copy of MaterialMaster
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MaterialMasterImplCopyWith<_$MaterialMasterImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
