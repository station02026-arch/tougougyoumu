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
    @JsonKey(name: 'display_name') String? displayName, // Button Label Override
    @JsonKey(name: 'connection_type') String? connectionType,
    @JsonKey(name: 'connection_rules') @Default({}) Map<String, dynamic> connectionRules,
    @JsonKey(name: 'shape_data') @Default({}) Map<String, dynamic> shapeData,
    @JsonKey(name: 'menu_group_id') int? menuGroupId,
    @JsonKey(name: 'menu_group_name') String? menuGroupName,
    @JsonKey(name: 'menu_group_icon') String? menuGroupIcon,
    @JsonKey(name: 'group_sort_order') @Default(0) int groupSortOrder,
    @JsonKey(name: 'row_index') @Default(1) int rowIndex, // 1 or 2
  }) = _MaterialMaster;

  factory MaterialMaster.fromJson(Map<String, dynamic> json) =>
      _$MaterialMasterFromJson(json);
}
