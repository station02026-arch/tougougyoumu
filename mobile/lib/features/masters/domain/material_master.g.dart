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
      connectionType: json['connection_type'] as String?,
      connectionRules:
          json['connection_rules'] as Map<String, dynamic>? ?? const {},
      shapeData: json['shape_data'] as Map<String, dynamic>? ?? const {},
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
  'connection_type': instance.connectionType,
  'connection_rules': instance.connectionRules,
  'shape_data': instance.shapeData,
};
