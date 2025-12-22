import 'package:freezed_annotation/freezed_annotation.dart';

part 'material_master.freezed.dart';
part 'material_master.g.dart';

@freezed
class MaterialMaster with _$MaterialMaster {
  const factory MaterialMaster({
    required int id,
    required String category,
    required String name,
    required String size,
    @JsonKey(name: 'unit_price') @Default(0) int unitPrice,
    @JsonKey(name: 'drawing_master_id') int? drawingMasterId,
    @JsonKey(name: 'connection_type') String? connectionType,
    @JsonKey(name: 'connection_rules') @Default({}) Map<String, dynamic> connectionRules,
    @JsonKey(name: 'shape_data') @Default({}) Map<String, dynamic> shapeData,
  }) = _MaterialMaster;

  factory MaterialMaster.fromJson(Map<String, dynamic> json) =>
      _$MaterialMasterFromJson(json);
}
