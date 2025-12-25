// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'material_master.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$MaterialMasterImpl _$$MaterialMasterImplFromJson(Map<String, dynamic> json) =>
    _$MaterialMasterImpl(
      id: (json['id'] as num).toInt(),
      category: json['category'] as String,
      name: json['name'] as String,
      size: json['size'] as String,
      unitPrice: (json['unit_price'] as num?)?.toInt() ?? 0,
      drawingMasterId: (json['drawing_master_id'] as num?)?.toInt(),
      displayName: json['display_name'] as String?,
      connectionType: json['connection_type'] as String?,
      connectionRules:
          json['connection_rules'] as Map<String, dynamic>? ?? const {},
      shapeData: json['shape_data'] as Map<String, dynamic>? ?? const {},
      menuGroupId: (json['menu_group_id'] as num?)?.toInt(),
      menuGroupName: json['menu_group_name'] as String?,
      menuGroupIcon: json['menu_group_icon'] as String?,
      groupSortOrder: (json['group_sort_order'] as num?)?.toInt() ?? 0,
      rowIndex: (json['row_index'] as num?)?.toInt() ?? 1,
    );

Map<String, dynamic> _$$MaterialMasterImplToJson(
  _$MaterialMasterImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'category': instance.category,
  'name': instance.name,
  'size': instance.size,
  'unit_price': instance.unitPrice,
  'drawing_master_id': instance.drawingMasterId,
  'display_name': instance.displayName,
  'connection_type': instance.connectionType,
  'connection_rules': instance.connectionRules,
  'shape_data': instance.shapeData,
  'menu_group_id': instance.menuGroupId,
  'menu_group_name': instance.menuGroupName,
  'menu_group_icon': instance.menuGroupIcon,
  'group_sort_order': instance.groupSortOrder,
  'row_index': instance.rowIndex,
};
