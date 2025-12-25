// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'drawing_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$DrawingState {
  List<DrawingElement> get elements => throw _privateConstructorUsedError;
  String get selectedCategory => throw _privateConstructorUsedError;
  String get selectedSize => throw _privateConstructorUsedError;
  MaterialMaster? get selectedPart =>
      throw _privateConstructorUsedError; // Replaces selectedType
  double get currentRotation => throw _privateConstructorUsedError;
  double get currentBend =>
      throw _privateConstructorUsedError; // Default -90 (Up)
  double get selectedLength =>
      throw _privateConstructorUsedError; // Default length for pipes (mm)
  Offset? get ghostPosition =>
      throw _privateConstructorUsedError; // Preview position
  // Sequential Drawing Fields
  DrawingDirection? get drawingDirection => throw _privateConstructorUsedError;
  ConnectionPoint? get activeConnectionPoint =>
      throw _privateConstructorUsedError; // Where the NEXT part connects
  String? get lastElementId =>
      throw _privateConstructorUsedError; // ID of the tip element
  bool get isExistingMode =>
      throw _privateConstructorUsedError; // Existing pipe mode (Renovation)
  ConnectionPoint? get lastRegularConnectionPoint =>
      throw _privateConstructorUsedError; // Save main-line anchor
  // Auto-Jump Queue
  List<ConnectionPoint> get unresolvedBranches =>
      throw _privateConstructorUsedError; // UI Logic
  bool get isReducingMode => throw _privateConstructorUsedError;

  /// Create a copy of DrawingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $DrawingStateCopyWith<DrawingState> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DrawingStateCopyWith<$Res> {
  factory $DrawingStateCopyWith(
    DrawingState value,
    $Res Function(DrawingState) then,
  ) = _$DrawingStateCopyWithImpl<$Res, DrawingState>;
  @useResult
  $Res call({
    List<DrawingElement> elements,
    String selectedCategory,
    String selectedSize,
    MaterialMaster? selectedPart,
    double currentRotation,
    double currentBend,
    double selectedLength,
    Offset? ghostPosition,
    DrawingDirection? drawingDirection,
    ConnectionPoint? activeConnectionPoint,
    String? lastElementId,
    bool isExistingMode,
    ConnectionPoint? lastRegularConnectionPoint,
    List<ConnectionPoint> unresolvedBranches,
    bool isReducingMode,
  });

  $MaterialMasterCopyWith<$Res>? get selectedPart;
}

/// @nodoc
class _$DrawingStateCopyWithImpl<$Res, $Val extends DrawingState>
    implements $DrawingStateCopyWith<$Res> {
  _$DrawingStateCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of DrawingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? elements = null,
    Object? selectedCategory = null,
    Object? selectedSize = null,
    Object? selectedPart = freezed,
    Object? currentRotation = null,
    Object? currentBend = null,
    Object? selectedLength = null,
    Object? ghostPosition = freezed,
    Object? drawingDirection = freezed,
    Object? activeConnectionPoint = freezed,
    Object? lastElementId = freezed,
    Object? isExistingMode = null,
    Object? lastRegularConnectionPoint = freezed,
    Object? unresolvedBranches = null,
    Object? isReducingMode = null,
  }) {
    return _then(
      _value.copyWith(
            elements: null == elements
                ? _value.elements
                : elements // ignore: cast_nullable_to_non_nullable
                      as List<DrawingElement>,
            selectedCategory: null == selectedCategory
                ? _value.selectedCategory
                : selectedCategory // ignore: cast_nullable_to_non_nullable
                      as String,
            selectedSize: null == selectedSize
                ? _value.selectedSize
                : selectedSize // ignore: cast_nullable_to_non_nullable
                      as String,
            selectedPart: freezed == selectedPart
                ? _value.selectedPart
                : selectedPart // ignore: cast_nullable_to_non_nullable
                      as MaterialMaster?,
            currentRotation: null == currentRotation
                ? _value.currentRotation
                : currentRotation // ignore: cast_nullable_to_non_nullable
                      as double,
            currentBend: null == currentBend
                ? _value.currentBend
                : currentBend // ignore: cast_nullable_to_non_nullable
                      as double,
            selectedLength: null == selectedLength
                ? _value.selectedLength
                : selectedLength // ignore: cast_nullable_to_non_nullable
                      as double,
            ghostPosition: freezed == ghostPosition
                ? _value.ghostPosition
                : ghostPosition // ignore: cast_nullable_to_non_nullable
                      as Offset?,
            drawingDirection: freezed == drawingDirection
                ? _value.drawingDirection
                : drawingDirection // ignore: cast_nullable_to_non_nullable
                      as DrawingDirection?,
            activeConnectionPoint: freezed == activeConnectionPoint
                ? _value.activeConnectionPoint
                : activeConnectionPoint // ignore: cast_nullable_to_non_nullable
                      as ConnectionPoint?,
            lastElementId: freezed == lastElementId
                ? _value.lastElementId
                : lastElementId // ignore: cast_nullable_to_non_nullable
                      as String?,
            isExistingMode: null == isExistingMode
                ? _value.isExistingMode
                : isExistingMode // ignore: cast_nullable_to_non_nullable
                      as bool,
            lastRegularConnectionPoint: freezed == lastRegularConnectionPoint
                ? _value.lastRegularConnectionPoint
                : lastRegularConnectionPoint // ignore: cast_nullable_to_non_nullable
                      as ConnectionPoint?,
            unresolvedBranches: null == unresolvedBranches
                ? _value.unresolvedBranches
                : unresolvedBranches // ignore: cast_nullable_to_non_nullable
                      as List<ConnectionPoint>,
            isReducingMode: null == isReducingMode
                ? _value.isReducingMode
                : isReducingMode // ignore: cast_nullable_to_non_nullable
                      as bool,
          )
          as $Val,
    );
  }

  /// Create a copy of DrawingState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $MaterialMasterCopyWith<$Res>? get selectedPart {
    if (_value.selectedPart == null) {
      return null;
    }

    return $MaterialMasterCopyWith<$Res>(_value.selectedPart!, (value) {
      return _then(_value.copyWith(selectedPart: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$DrawingStateImplCopyWith<$Res>
    implements $DrawingStateCopyWith<$Res> {
  factory _$$DrawingStateImplCopyWith(
    _$DrawingStateImpl value,
    $Res Function(_$DrawingStateImpl) then,
  ) = __$$DrawingStateImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    List<DrawingElement> elements,
    String selectedCategory,
    String selectedSize,
    MaterialMaster? selectedPart,
    double currentRotation,
    double currentBend,
    double selectedLength,
    Offset? ghostPosition,
    DrawingDirection? drawingDirection,
    ConnectionPoint? activeConnectionPoint,
    String? lastElementId,
    bool isExistingMode,
    ConnectionPoint? lastRegularConnectionPoint,
    List<ConnectionPoint> unresolvedBranches,
    bool isReducingMode,
  });

  @override
  $MaterialMasterCopyWith<$Res>? get selectedPart;
}

/// @nodoc
class __$$DrawingStateImplCopyWithImpl<$Res>
    extends _$DrawingStateCopyWithImpl<$Res, _$DrawingStateImpl>
    implements _$$DrawingStateImplCopyWith<$Res> {
  __$$DrawingStateImplCopyWithImpl(
    _$DrawingStateImpl _value,
    $Res Function(_$DrawingStateImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of DrawingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? elements = null,
    Object? selectedCategory = null,
    Object? selectedSize = null,
    Object? selectedPart = freezed,
    Object? currentRotation = null,
    Object? currentBend = null,
    Object? selectedLength = null,
    Object? ghostPosition = freezed,
    Object? drawingDirection = freezed,
    Object? activeConnectionPoint = freezed,
    Object? lastElementId = freezed,
    Object? isExistingMode = null,
    Object? lastRegularConnectionPoint = freezed,
    Object? unresolvedBranches = null,
    Object? isReducingMode = null,
  }) {
    return _then(
      _$DrawingStateImpl(
        elements: null == elements
            ? _value._elements
            : elements // ignore: cast_nullable_to_non_nullable
                  as List<DrawingElement>,
        selectedCategory: null == selectedCategory
            ? _value.selectedCategory
            : selectedCategory // ignore: cast_nullable_to_non_nullable
                  as String,
        selectedSize: null == selectedSize
            ? _value.selectedSize
            : selectedSize // ignore: cast_nullable_to_non_nullable
                  as String,
        selectedPart: freezed == selectedPart
            ? _value.selectedPart
            : selectedPart // ignore: cast_nullable_to_non_nullable
                  as MaterialMaster?,
        currentRotation: null == currentRotation
            ? _value.currentRotation
            : currentRotation // ignore: cast_nullable_to_non_nullable
                  as double,
        currentBend: null == currentBend
            ? _value.currentBend
            : currentBend // ignore: cast_nullable_to_non_nullable
                  as double,
        selectedLength: null == selectedLength
            ? _value.selectedLength
            : selectedLength // ignore: cast_nullable_to_non_nullable
                  as double,
        ghostPosition: freezed == ghostPosition
            ? _value.ghostPosition
            : ghostPosition // ignore: cast_nullable_to_non_nullable
                  as Offset?,
        drawingDirection: freezed == drawingDirection
            ? _value.drawingDirection
            : drawingDirection // ignore: cast_nullable_to_non_nullable
                  as DrawingDirection?,
        activeConnectionPoint: freezed == activeConnectionPoint
            ? _value.activeConnectionPoint
            : activeConnectionPoint // ignore: cast_nullable_to_non_nullable
                  as ConnectionPoint?,
        lastElementId: freezed == lastElementId
            ? _value.lastElementId
            : lastElementId // ignore: cast_nullable_to_non_nullable
                  as String?,
        isExistingMode: null == isExistingMode
            ? _value.isExistingMode
            : isExistingMode // ignore: cast_nullable_to_non_nullable
                  as bool,
        lastRegularConnectionPoint: freezed == lastRegularConnectionPoint
            ? _value.lastRegularConnectionPoint
            : lastRegularConnectionPoint // ignore: cast_nullable_to_non_nullable
                  as ConnectionPoint?,
        unresolvedBranches: null == unresolvedBranches
            ? _value._unresolvedBranches
            : unresolvedBranches // ignore: cast_nullable_to_non_nullable
                  as List<ConnectionPoint>,
        isReducingMode: null == isReducingMode
            ? _value.isReducingMode
            : isReducingMode // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class _$DrawingStateImpl implements _DrawingState {
  const _$DrawingStateImpl({
    final List<DrawingElement> elements = const [],
    this.selectedCategory = 'HIVP',
    this.selectedSize = '13',
    this.selectedPart = null,
    this.currentRotation = 0,
    this.currentBend = -90.0,
    this.selectedLength = 1000.0,
    this.ghostPosition = null,
    this.drawingDirection = null,
    this.activeConnectionPoint = null,
    this.lastElementId = null,
    this.isExistingMode = false,
    this.lastRegularConnectionPoint = null,
    final List<ConnectionPoint> unresolvedBranches = const [],
    this.isReducingMode = false,
  }) : _elements = elements,
       _unresolvedBranches = unresolvedBranches;

  final List<DrawingElement> _elements;
  @override
  @JsonKey()
  List<DrawingElement> get elements {
    if (_elements is EqualUnmodifiableListView) return _elements;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_elements);
  }

  @override
  @JsonKey()
  final String selectedCategory;
  @override
  @JsonKey()
  final String selectedSize;
  @override
  @JsonKey()
  final MaterialMaster? selectedPart;
  // Replaces selectedType
  @override
  @JsonKey()
  final double currentRotation;
  @override
  @JsonKey()
  final double currentBend;
  // Default -90 (Up)
  @override
  @JsonKey()
  final double selectedLength;
  // Default length for pipes (mm)
  @override
  @JsonKey()
  final Offset? ghostPosition;
  // Preview position
  // Sequential Drawing Fields
  @override
  @JsonKey()
  final DrawingDirection? drawingDirection;
  @override
  @JsonKey()
  final ConnectionPoint? activeConnectionPoint;
  // Where the NEXT part connects
  @override
  @JsonKey()
  final String? lastElementId;
  // ID of the tip element
  @override
  @JsonKey()
  final bool isExistingMode;
  // Existing pipe mode (Renovation)
  @override
  @JsonKey()
  final ConnectionPoint? lastRegularConnectionPoint;
  // Save main-line anchor
  // Auto-Jump Queue
  final List<ConnectionPoint> _unresolvedBranches;
  // Save main-line anchor
  // Auto-Jump Queue
  @override
  @JsonKey()
  List<ConnectionPoint> get unresolvedBranches {
    if (_unresolvedBranches is EqualUnmodifiableListView)
      return _unresolvedBranches;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_unresolvedBranches);
  }

  // UI Logic
  @override
  @JsonKey()
  final bool isReducingMode;

  @override
  String toString() {
    return 'DrawingState(elements: $elements, selectedCategory: $selectedCategory, selectedSize: $selectedSize, selectedPart: $selectedPart, currentRotation: $currentRotation, currentBend: $currentBend, selectedLength: $selectedLength, ghostPosition: $ghostPosition, drawingDirection: $drawingDirection, activeConnectionPoint: $activeConnectionPoint, lastElementId: $lastElementId, isExistingMode: $isExistingMode, lastRegularConnectionPoint: $lastRegularConnectionPoint, unresolvedBranches: $unresolvedBranches, isReducingMode: $isReducingMode)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DrawingStateImpl &&
            const DeepCollectionEquality().equals(other._elements, _elements) &&
            (identical(other.selectedCategory, selectedCategory) ||
                other.selectedCategory == selectedCategory) &&
            (identical(other.selectedSize, selectedSize) ||
                other.selectedSize == selectedSize) &&
            (identical(other.selectedPart, selectedPart) ||
                other.selectedPart == selectedPart) &&
            (identical(other.currentRotation, currentRotation) ||
                other.currentRotation == currentRotation) &&
            (identical(other.currentBend, currentBend) ||
                other.currentBend == currentBend) &&
            (identical(other.selectedLength, selectedLength) ||
                other.selectedLength == selectedLength) &&
            (identical(other.ghostPosition, ghostPosition) ||
                other.ghostPosition == ghostPosition) &&
            (identical(other.drawingDirection, drawingDirection) ||
                other.drawingDirection == drawingDirection) &&
            (identical(other.activeConnectionPoint, activeConnectionPoint) ||
                other.activeConnectionPoint == activeConnectionPoint) &&
            (identical(other.lastElementId, lastElementId) ||
                other.lastElementId == lastElementId) &&
            (identical(other.isExistingMode, isExistingMode) ||
                other.isExistingMode == isExistingMode) &&
            (identical(
                  other.lastRegularConnectionPoint,
                  lastRegularConnectionPoint,
                ) ||
                other.lastRegularConnectionPoint ==
                    lastRegularConnectionPoint) &&
            const DeepCollectionEquality().equals(
              other._unresolvedBranches,
              _unresolvedBranches,
            ) &&
            (identical(other.isReducingMode, isReducingMode) ||
                other.isReducingMode == isReducingMode));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    const DeepCollectionEquality().hash(_elements),
    selectedCategory,
    selectedSize,
    selectedPart,
    currentRotation,
    currentBend,
    selectedLength,
    ghostPosition,
    drawingDirection,
    activeConnectionPoint,
    lastElementId,
    isExistingMode,
    lastRegularConnectionPoint,
    const DeepCollectionEquality().hash(_unresolvedBranches),
    isReducingMode,
  );

  /// Create a copy of DrawingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DrawingStateImplCopyWith<_$DrawingStateImpl> get copyWith =>
      __$$DrawingStateImplCopyWithImpl<_$DrawingStateImpl>(this, _$identity);
}

abstract class _DrawingState implements DrawingState {
  const factory _DrawingState({
    final List<DrawingElement> elements,
    final String selectedCategory,
    final String selectedSize,
    final MaterialMaster? selectedPart,
    final double currentRotation,
    final double currentBend,
    final double selectedLength,
    final Offset? ghostPosition,
    final DrawingDirection? drawingDirection,
    final ConnectionPoint? activeConnectionPoint,
    final String? lastElementId,
    final bool isExistingMode,
    final ConnectionPoint? lastRegularConnectionPoint,
    final List<ConnectionPoint> unresolvedBranches,
    final bool isReducingMode,
  }) = _$DrawingStateImpl;

  @override
  List<DrawingElement> get elements;
  @override
  String get selectedCategory;
  @override
  String get selectedSize;
  @override
  MaterialMaster? get selectedPart; // Replaces selectedType
  @override
  double get currentRotation;
  @override
  double get currentBend; // Default -90 (Up)
  @override
  double get selectedLength; // Default length for pipes (mm)
  @override
  Offset? get ghostPosition; // Preview position
  // Sequential Drawing Fields
  @override
  DrawingDirection? get drawingDirection;
  @override
  ConnectionPoint? get activeConnectionPoint; // Where the NEXT part connects
  @override
  String? get lastElementId; // ID of the tip element
  @override
  bool get isExistingMode; // Existing pipe mode (Renovation)
  @override
  ConnectionPoint? get lastRegularConnectionPoint; // Save main-line anchor
  // Auto-Jump Queue
  @override
  List<ConnectionPoint> get unresolvedBranches; // UI Logic
  @override
  bool get isReducingMode;

  /// Create a copy of DrawingState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DrawingStateImplCopyWith<_$DrawingStateImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
