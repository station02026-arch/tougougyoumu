import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import '../domain/drawing_element.dart';
import '../domain/connection_point.dart'; // Added
import '../../masters/domain/material_master.dart';

part 'drawing_state.freezed.dart';

enum DrawingDirection {
  leftToRight,
  rightToLeft,
}

@freezed
sealed class DrawingState with _$DrawingState {
  const factory DrawingState({
    @Default([]) List<DrawingElement> elements,
    @Default('HIVP') String selectedCategory,

    @Default('13') String selectedSize,
    @Default(null) MaterialMaster? selectedPart, // Replaces selectedType
    @Default(0) double currentRotation,
    @Default(-90.0) double currentBend, // Default -90 (Up)
    @Default(1000.0) double selectedLength, // Default length for pipes (mm)
    @Default(null) Offset? ghostPosition, // Preview position
    
    // Sequential Drawing Fields
    @Default(null) DrawingDirection? drawingDirection,
    @Default(null) ConnectionPoint? activeConnectionPoint, // Where the NEXT part connects
    @Default(null) String? lastElementId, // ID of the tip element
    @Default(false) bool isExistingMode, // Existing pipe mode (Renovation)
    
    @Default(null) ConnectionPoint? lastRegularConnectionPoint, // Save main-line anchor
    
    // Auto-Jump Queue
    @Default([]) List<ConnectionPoint> unresolvedBranches, 
    
    // UI Logic
    @Default(false) bool isReducingMode,
  }) = _DrawingState;
}
