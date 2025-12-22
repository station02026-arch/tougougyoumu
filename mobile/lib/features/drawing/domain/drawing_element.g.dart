// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'drawing_element.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$DrawingElementImpl _$$DrawingElementImplFromJson(Map<String, dynamic> json) =>
    _$DrawingElementImpl(
      id: json['id'] as String,
      type: json['type'] as String,
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
      properties: json['properties'] as Map<String, dynamic>? ?? const {},
    );

Map<String, dynamic> _$$DrawingElementImplToJson(
  _$DrawingElementImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'type': instance.type,
  'x': instance.x,
  'y': instance.y,
  'rotation': instance.rotation,
  'properties': instance.properties,
};
