import 'package:freezed_annotation/freezed_annotation.dart';

part 'drawing_element.freezed.dart';
part 'drawing_element.g.dart';

@freezed
sealed class DrawingElement with _$DrawingElement {
  const factory DrawingElement({
    required String id,
    required String type, // 'pipe', 'elbow', 'tee', etc.
    required double x,
    required double y,
    @Default(0.0) double rotation,
    @Default({}) Map<String, dynamic> properties,
  }) = _DrawingElement;

  factory DrawingElement.fromJson(Map<String, dynamic> json) =>
      _$DrawingElementFromJson(json);
}
