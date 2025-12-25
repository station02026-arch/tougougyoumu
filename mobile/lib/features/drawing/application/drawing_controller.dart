import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';
import 'dart:async'; // Added
import '../domain/drawing_element.dart';
import '../domain/connection_point.dart'; // Added
import '../data/drawing_repository.dart';
import 'drawing_state.dart';
import 'dart:math' as math;

import '../../masters/domain/material_master.dart';

part 'drawing_controller.g.dart';

@riverpod
class DrawingController extends _$DrawingController {
  Timer? _saveDebouncer;

  @override
  DrawingState build() {
    return const DrawingState();
  }

  Future<void> loadDrawing(String projectId) async {
    try {
      final repository = ref.read(drawingRepositoryProvider);
      final elements = await repository.fetchDrawing(projectId);
      state = state.copyWith(
        elements: elements,
        drawingDirection: elements.isNotEmpty ? DrawingDirection.leftToRight : null,
      );
    } catch (e) {
      debugPrint('Failed to load drawing: $e');
    }
  }

  void setDirection(DrawingDirection direction) {
    // Reset drawing with new direction
    state = DrawingState(
      drawingDirection: direction,
      elements: [],
      activeConnectionPoint: null,
      lastElementId: null,
    );
  }

  void selectCategory(String category) {
    bool nextExisting = state.isExistingMode;
    if (category == '量水器') {
        nextExisting = true;
    } else if (state.selectedCategory == '量水器') {
        // Leaving Water Meter category, return to New mode
        nextExisting = false;
    }

    state = state.copyWith(
        selectedCategory: category, 
        selectedPart: null,
        isExistingMode: nextExisting,
    );
    _autoUpdateGhost();
  }

  void _syncSelectedSizeWithActivePoint() {
    if (state.activeConnectionPoint != null && state.activeConnectionPoint!.size != null) {
        final targetSize = normalizeSize(state.activeConnectionPoint!.size!);
        // Only update if different
        if (state.selectedSize != targetSize) {
           state = state.copyWith(selectedSize: targetSize);
        }
    }
  }

  /// Synchronizes Category, Size, and Part based on the current active connection point.
  void syncSelection(List<MaterialMaster> allMaterials) {
      if (state.activeConnectionPoint == null) return;
      final target = state.activeConnectionPoint!;
      
      // 1. Sync Size
      if (target.size != null && target.size!.isNotEmpty) {
          final targetSize = normalizeSize(target.size!);
          if (state.selectedSize != targetSize) {
              state = state.copyWith(selectedSize: targetSize);
          }
      }

      // 2. Check Compatibility & Auto-pick
      bool isCompatible = false;
      if (state.selectedPart != null) {
          isCompatible = checkCompatibilityForPart(state.selectedPart!);
      }

      if (!isCompatible) {
          // Disable Auto-Pick to prevent errors. User must manually select shape.
          state = state.copyWith(selectedPart: null);
      }
  }



  void selectSize(String size) {
    state = state.copyWith(selectedSize: size);
    _autoUpdateGhost();
  }

  void selectPart(MaterialMaster part) {
    // If selecting the same part, check if we should rotate (e.g. Elbow)
    if (state.selectedPart?.id == part.id) {
        final type = _deriveType(part);
        if (type == 'elbow') {
            double newBend = (state.currentBend + 45) % 360;
            state = state.copyWith(
                currentBend: newBend,
                isExistingMode: part.category == '量水器' ? true : state.isExistingMode,
            );
            print('DEBUG: Tapped Elbow Button again. Next Bend: $newBend');
        } else if (type == 'tee') { // If same tee is selected, rotate its branch
            double newBend = (state.currentBend + 45) % 360; // Rotate by 45 degrees for tee
            state = state.copyWith(
                currentBend: newBend,
                isExistingMode: part.category == '量水器' ? true : state.isExistingMode,
            );
            print('DEBUG: Tapped Tee Button again. Next Bend: $newBend');
        }
    } else {
        // New part selection, reset bend
        // Default Bend: Elbow=-90 (Up), Tee=-90 (Up)
        bool nextExisting = state.isExistingMode;
        if (part.category == '量水器') {
            nextExisting = true;
        } else if (state.selectedPart?.category == '量水器') {
            // Picking something else when a meter was selected
            nextExisting = false;
        }

        state = state.copyWith(
            selectedPart: part, 
            currentBend: -90.0,
            selectedSize: normalizeSize(part.size), // Sync size
            selectedCategory: part.category, // Sync category
            isExistingMode: nextExisting,
        );
    }
    _autoUpdateGhost();
  }

  void setLength(double length) {
    state = state.copyWith(selectedLength: length);
    _autoUpdateGhost();
  }

  void undo(List<MaterialMaster>? allMaterials) {
    if (state.elements.isEmpty) return;

    final newElements = List<DrawingElement>.from(state.elements);
    newElements.removeLast();
    
    // Determine new last element and active point
    String? lastId;
    ConnectionPoint? activePoint;

    if (newElements.isNotEmpty) {
      final last = newElements.last;
      lastId = last.id;
      
      // Recalculate Active Point from the RESTORED last element
      // Code duplicated from _recalculateActivePointForLastElement but we need to return the value here 
      // or simply call that method and update state later? 
      // _recalculateActivePointForLastElement updates state directly.
      // So let's split that method or use it carefully.
      
      // Better: Update state with new list FIRST, then call recalculate.
    }

    state = state.copyWith(
        elements: newElements,
        lastElementId: lastId,
        activeConnectionPoint: activePoint // Temporarily null
    );
    
    if (newElements.isNotEmpty) {
      _recalculateActivePointForLastElement(newElements.last);
    } else {
       // Reset if no elements left
       state = state.copyWith(activeConnectionPoint: null, ghostPosition: null);
    }
    
    // Auto-Select compatible part to restore "Placement Focus"
    if (allMaterials != null) {
        syncSelection(allMaterials);
    }
    
    _autoUpdateGhost();
  }


  // New: Auto-calculate ghost position based on active connection
  void _autoUpdateGhost() {
    if (state.selectedPart == null) return;
    
    // If we haven't started direction yet, do nothing (wait for user)
    // if (state.drawingDirection == null) return; // Allow ghost for initial?


    // Logic:
    // NO CONTENT - I will use multi_replace.
    Offset? computedPos;
    double computedRot = 0;

    if (state.elements.isEmpty) {
       // First Element: Always show at (0,0)
       computedPos = Offset.zero; 
       
       if (state.drawingDirection == DrawingDirection.rightToLeft) {
          computedRot = 180;
       } else {
          computedRot = 0; // Left to Right
       }
    } else if (state.activeConnectionPoint != null) {
       final target = state.activeConnectionPoint!;
       
       // Get Raw Ports (Rotation 0) of the Ghost
       final ghostType = _deriveType(state.selectedPart!);
       final ghostRules = state.selectedPart!.connectionRules;
       final rawPoints = _getPointsFromRulesOrType(
           ghostRules, 
           ghostType, 
           0, 
           length: state.selectedLength,
           properties: {
               'bend': state.currentBend,
               'size': state.selectedPart!.size // IMPORTANT: Pass size for check
           }
       );
       
       if (rawPoints.isNotEmpty) {
          // Iterate potential entry ports
          for (final p in rawPoints) {
              final entryPoint = p;
              
              if (!_isCompatible(target, entryPoint)) continue; 

              computedRot = target.angle - entryPoint.angle - 180;
              computedRot = computedRot % 360; 

              final rotatedEntry = _rotatePoint(entryPoint, computedRot);
              final potentialPos = target.position - rotatedEntry.position;
              
              computedPos = potentialPos;
              print('DEBUG: AutoGhost - VALID Connection at Index ${rawPoints.indexOf(p)}. Target:${target.typeStr}/${target.size} <-> Entry:${entryPoint.typeStr}/${entryPoint.size}');
              break; 
          }
          
          if (computedPos == null) {
              print('DEBUG: AutoGhost - No Valid Entry found. Target:${state.activeConnectionPoint?.typeStr}/${state.activeConnectionPoint?.size}');
          }

       } else {
          print('DEBUG: AutoGhost - No Raw Points found for ghost!');
       }
    }

    state = state.copyWith(
       ghostPosition: computedPos,
       currentRotation: computedRot,
    );
  }

  // Legacy/Manual update ignored or redirected?
  void updateGhostPosition(Offset? position, {List<MaterialMaster>? allMaterials}) {
    if (position == null) {
      state = state.copyWith(ghostPosition: null);
      return;
    }

    final type = state.selectedPart != null ? _deriveType(state.selectedPart!) : null;
    
    // Special Flow for MC Union: Snap to Pipe and Auto-Select Size
    if (type == 'mc_union') {
      DrawingElement? targetPipe;
      double minDist = 30.0; // Distance threshold for scanning pipes
      
      for (final el in state.elements) {
        if (el.type != 'pipe') continue;
        
        // Local coordinates relative to pipe
        final dx = position.dx - el.x;
        final dy = position.dy - el.y;
        final rad = el.rotation * math.pi / 180.0;
        
        final localX = dx * math.cos(-rad) - dy * math.sin(-rad);
        final localY = dx * math.sin(-rad) + dy * math.cos(-rad);
        
        final len = (el.properties['length'] as num?)?.toDouble() ?? 1000.0;
        final halfLen = (len / 10.0) / 2.0;

        // Check if cursor is within pipe's longitudinal range and close to axis
        if (localX.abs() <= halfLen + 5 && localY.abs() <= 20.0) {
          if (localY.abs() < minDist) {
            minDist = localY.abs();
            targetPipe = el;
          }
        }
      }

      if (targetPipe != null) {
        final pipeSize = targetPipe.properties['size'] as String?;
        if (pipeSize != null && allMaterials != null) {
          final normalizedSize = normalizeSize(pipeSize);
          if (state.selectedSize != normalizedSize) {
            // Find MC Union material of matching size
            final matching = allMaterials.cast<MaterialMaster?>().firstWhere(
                (m) => m!.name.contains('MCユニオン') && normalizeSize(m.size) == normalizedSize,
                orElse: () => null
            );
            if (matching != null) {
               state = state.copyWith(
                 selectedSize: normalizedSize,
                 selectedPart: matching,
               );
            }
          }
        }

        // Snap Ghost to Pipe Axis
        final rad = targetPipe.rotation * math.pi / 180.0;
        final dx = position.dx - targetPipe.x;
        final dy = position.dy - targetPipe.y;
        final progress = dx * math.cos(-rad) - dy * math.sin(-rad);
        
        final snappedX = targetPipe.x + progress * math.cos(rad);
        final snappedY = targetPipe.y + progress * math.sin(rad);

        state = state.copyWith(
          ghostPosition: Offset(snappedX, snappedY),
          currentRotation: targetPipe.rotation,
        );
        return;
      }
    }

    _autoUpdateGhost();
  }
  
  void placeElement(List<MaterialMaster> allMaterials) {
    if (state.ghostPosition == null || state.selectedPart == null) return;

    final part = state.selectedPart!;
    final typeBase = _deriveType(part); 
    
    // Auto-Label Calculation
    final labelOffset = _calculateAutoLabelPosition(state.ghostPosition!.dx, state.ghostPosition!.dy, state.elements);

    // Create new element
    final newElement = DrawingElement(
      id: const Uuid().v4(),
      type: typeBase,
      x: state.ghostPosition!.dx,
      y: state.ghostPosition!.dy,
      rotation: state.currentRotation,
      materialMasterId: part.id, 
      isExisting: state.isExistingMode,
      
      // Auto-Label Properties
      // Auto-Label Properties
      labelX: typeBase == 'pipe' 
          ? (math.cos((state.currentRotation + 90) * math.pi / 180.0) * 15.0) 
          : labelOffset.dx,
      labelY: typeBase == 'pipe' 
          ? (math.sin((state.currentRotation + 90) * math.pi / 180.0) * 15.0) 
          : labelOffset.dy,
      labelText: typeBase == 'pipe' ? (state.selectedLength?.toInt().toString() ?? '1000') : null,

      properties: {
        'category': state.selectedCategory,
        'size': state.selectedSize,
        'name': part.name,
        'length': state.selectedLength,
        'shape_data': part.shapeData,
        'connection_rules': part.connectionRules,
        'bend': state.currentBend, 
      },
    );

    // Calculate New Active Connection Point (Exit Port)
    final rawPoints = _getPointsFromRulesOrType(
        part.connectionRules, 
        typeBase, 
        0, 
        length: state.selectedLength,
        properties: {
          'bend': state.currentBend, 
          'size': state.selectedSize 
        }
    );
    
    ConnectionPoint? nextActive;
    ConnectionPoint? entryPoint;
    
    if (state.activeConnectionPoint != null) {
        final targetPos = state.activeConnectionPoint!.position;
        final ghostPos = state.ghostPosition!;
        
        for (final p in rawPoints) {
            final rotated = _rotatePoint(p, state.currentRotation);
            final globalP = ghostPos + rotated.position;
            
            if ((globalP - targetPos).distance < 5.0) { 
                entryPoint = p;
                break;
            }
        }
    }
    
    entryPoint ??= rawPoints.isNotEmpty ? rawPoints[0] : null;

    final exitCandidates = rawPoints.where((p) => p != entryPoint).toList();
    
    if (exitCandidates.isNotEmpty) {
       final rawExit = exitCandidates.first;
       final rotatedExit = _rotatePoint(rawExit, state.currentRotation);
       
       final globalPos = state.ghostPosition! + rotatedExit.position;
       final globalAngle = (rawExit.angle + state.currentRotation) % 360;
       
       nextActive = ConnectionPoint(globalPos, rawExit.gender, typeStr: rawExit.typeStr, size: rawExit.size, angle: globalAngle);
    } 

    // 3. Update State
    
    // [Auto-Jump Logic]
    List<ConnectionPoint> newQueue = List.from(state.unresolvedBranches);
    
    // A. Enqueue Branch if Tee
    if (typeBase == 'tee' && rawPoints.length > 2) {
        // Assuming P2 (Index 2) is the Branch
        final rawBranch = rawPoints[2];
        final rotatedBranch = _rotatePoint(rawBranch, state.currentRotation);
        final globalPos = state.ghostPosition! + rotatedBranch.position;
        final globalAngle = (rawBranch.angle + state.currentRotation) % 360;
        
        final branchPoint = ConnectionPoint(globalPos, rawBranch.gender, typeStr: rawBranch.typeStr, size: rawBranch.size, angle: globalAngle);
        newQueue.add(branchPoint);
        print('DEBUG: Enqueued Tee Branch. Queue size: ${newQueue.length}');
    }

    // Auto-update Active Point
    var nextLastRegular = state.lastRegularConnectionPoint;

    if (typeBase == 'mc_union') {
        // Sleeve placed. Revert to main line.
        if (state.lastRegularConnectionPoint != null) {
            nextActive = state.lastRegularConnectionPoint;
            nextLastRegular = null;
        }
    }

    state = state.copyWith(
      elements: [...state.elements, newElement],
      lastElementId: typeBase == 'mc_union' ? state.lastElementId : newElement.id, // Don't update lastId for sleeves
      activeConnectionPoint: nextActive, // This might be overwritten below if we jump
      lastRegularConnectionPoint: nextLastRegular,
      ghostPosition: null, // Reset ghost after placement
      selectedPart: null, // [User Request] Disable continuous placement
      unresolvedBranches: newQueue,
    );

    // Dynamic Rebalancing: Check if new element covered any existing labels
    _rebalanceLabels(state.elements);

    // [Auto-Jump Logic]
    // B. Auto-Jump if Cap (End of Line)
    if (typeBase == 'cap') {
       jumpToNextBranch(); // This will update state again if queue is not empty
    }
    
    // [User Request] Auto-Revert to New Mode after placing Water Meter
    if (typeBase == 'meter' || typeBase == 'eras_meter' || part.category == '量水器') {
        state = state.copyWith(
            isExistingMode: false,
            selectedCategory: state.selectedCategory == '量水器' ? '配管パーツ' : state.selectedCategory,
            selectedPart: null,
        );
    }

    // --- NEW: REDUCING FITTINGS AUTO-SWITCH ---
    // If we just placed a reducer (AxB), switch active size to the OUTPUT size.
    // 1. Check if we have a valid Next Active Point (the Exit Port)
    if (nextActive != null) {
        final nextSize = nextActive.size;
        
        // Only trigger switch if:
        // A. Valid output size exists
        // B. Output size is different from current Global Size
        // C. Output size is NOT null (which would mean ambiguous)
        if (nextSize != null && nextSize != state.selectedSize) {
            print('DEBUG: Auto-Switching Size from ${state.selectedSize} to $nextSize');
            state = state.copyWith(
                selectedSize: nextSize,
                isReducingMode: false, // Auto-revert to "Normal" mode as next pipe will be normal size
            );
        }
    }
    // ------------------------------------------

    // Auto-update Selected Size/Category/Part to match the NEWLY set Active Point (or Jumped Point)
    syncSelection(allMaterials);
    
    // Immediately update ghost for the *next* step
    _autoUpdateGhost();
  }

  void toggleExistingMode() {
      state = state.copyWith(isExistingMode: !state.isExistingMode);
  }

  void toggleReducingMode(List<MaterialMaster> allMaterials) {
      final newMode = !state.isReducingMode;
      
      String? nextSize = state.selectedSize;
      
      // Filter sizes relevant to the current category and NEW mode
      final candidates = allMaterials
          .where((m) => m.category == state.selectedCategory)
          .map((m) => m.size)
          .toSet()
          .toList();
          
      // Sort logic (Simple numeric-ish sort)
      candidates.sort((a, b) {
          // Normalize (remove x and just compare primary) for simple check
          final nA = normalizeSize(a.split('x')[0]);
          final nB = normalizeSize(b.split('x')[0]);
          // Try parse int
          final iA = int.tryParse(nA) ?? 999;
          final iB = int.tryParse(nB) ?? 999;
          return iA.compareTo(iB); 
      });

      final validSizes = candidates.where((s) {
          final hasX = s.contains('x');
          if (newMode) return hasX; // Reducing
          return !hasX; // Normal
      }).toList();
      
      // If current size is NOT in valid list, pick the first one
      if (!validSizes.contains(state.selectedSize)) {
          if (validSizes.isNotEmpty) {
              nextSize = validSizes.first;
          } else {
              // nextSize = null; // Error: selectedSize is non-nullable
              nextSize = state.selectedSize; // Fallback to current if no valid option
          }
      }

      state = state.copyWith(
          isReducingMode: newMode,
          selectedSize: nextSize!, // Safe because initialized with non-null and fallback is non-null
          selectedPart: null // Reset part selection to avoid invalid "Pipe in Reducing Mode" state
      );
  }

  // New: Public Method to Jump to next branch
  void jumpToNextBranch() {
      if (state.unresolvedBranches.isEmpty) return;
      
      final nextBranch = state.unresolvedBranches.first;
      final remaining = state.unresolvedBranches.sublist(1);
      
      state = state.copyWith(
          activeConnectionPoint: nextBranch,
          unresolvedBranches: remaining,
          // Reset interaction states
          selectedPart: null,
          ghostPosition: null,
          lastElementId: null, // Detach from the Cap we just placed
      );
      
      print('DEBUG: Jumped to Branch. Remaining: ${remaining.length}');
      // We might want to notify UI showing a Snackbar? 
      // Controller shouldn't do UI directly, but state change is enough for now.
  }

  // --- Helpers ---

  String _deriveType(MaterialMaster part) {
     // Force Eras detection by Name FIRST to override any potential DB misconfiguration
     final lowerName = part.name.toLowerCase();
     if (part.name.contains('エラス') || lowerName.contains('eras')) {
         if (part.name.contains('メーター') || lowerName.contains('meter')) return 'eras_meter';
         if (part.name.contains('メス') || lowerName.contains('female')) return 'eras_female';
         return 'eras_male';
     }

     if (part.name.contains('シモク') || lowerName.contains('shimoku') || lowerName.contains('simoku')) return 'shimoku';
     if (part.name.contains('MCユニオン') || lowerName.contains('mc union')) return 'mc_union';

     if (part.connectionRules['shape_type'] != null) return part.connectionRules['shape_type'];
     
     // Specific Shapes First
     if (part.name.contains('止水') || part.name.contains('Stop Valve')) return 'stop_valve';
     if (part.name.contains('ソケット') || part.name.contains('Socket')) return 'socket';
     if (part.name.contains('エルボ') || part.name.contains('Elbow')) return 'elbow';
     if (part.name.contains('チーズ') || part.name.contains('Tee')) return 'tee';
     if (part.name.contains('キャップ') || part.name.contains('Cap')) return 'cap';
     if (part.name.contains('バルブ') || part.name.contains('Valve') || part.name.contains('逆止')) return 'valve';

     // Eras Check
     if (part.name.contains('エラス') || part.name.contains('Eras')) {
         if (part.name.contains('メス') || part.name.contains('Female')) return 'eras_female';
         return 'eras_male';
     }

     // Generic Pipe Checks Last
     if (part.category == 'HIVP' || part.category == 'VP' || part.category == 'ポリパイプ' || part.category == '鉄管') return 'pipe';
     if (part.name.contains('パイプ') || part.name.contains('直管') || part.name.contains('Pipe')) return 'pipe';
     
     return 'unknown';
  }

  // Helper: Get points for an existing element
  List<ConnectionPoint> _getConnectionPointsForElement(DrawingElement element) {
     final rules = element.properties['connection_rules'];
     final type = element.properties['shape_type'] ?? element.type;
     final length = (element.properties['length'] as num?)?.toDouble();
     return _getPointsFromRulesOrType(rules, type, element.rotation, length: length, properties: element.properties);
  }

  // 1. Get Connection Points (Dynamic from JSON or fallback)
  List<ConnectionPoint> _getPointsFromRulesOrType(dynamic rules, String type, double rotation, {double? length,      Map<String, dynamic> properties = const {}
  }) {
      final List<ConnectionPoint> localPoints = [];
       
       // --- NEW: REDUCING FITTINGS SIZE PARSING ---
       String? primarySize;
       String? secondarySize;
       final rawSize = properties['size'] as String?;
       if (rawSize != null && rawSize.contains('x')) {
           final parts = rawSize.split('x');
           if (parts.length >= 2) {
               primarySize = parts[0];
               secondarySize = parts[1];
           }
       } else {
           primarySize = rawSize;
           secondarySize = rawSize;
       }
       // -------------------------------------------

       // If rules has explicit ports definitions, use them IF they have geometry!
       bool usedExplicitPorts = false;
       if (rules != null && rules is Map && rules.containsKey('ports')) {
          final ports = rules['ports'] as List;
          // Check if the FIRST port has position data. If not, assume all lack it.
          bool hasGeometry = false;
          if (ports.isNotEmpty && ports[0] is Map && (ports[0] as Map).containsKey('position')) {
              hasGeometry = true;
          }

          // [FIX] Ignore DB geometry for dynamic shapes (Elbow/Tee) to force internal logic
          // Internal logic handles 'bend' rotation and matches Painter dimensions better.
          if ((type == 'elbow' || type == 'tee' || type == 'stop_valve')) {
              hasGeometry = false;
              // print('DEBUG: Ignoring DB geometry for $type to use dynamic logic.');
          }

          if (hasGeometry) {
              usedExplicitPorts = true;
              for (var p in ports) {
                  if (p is Map) {
                      // Position
                      final posList = p['position'] as List?;
                      double dx = 0;
                      double dy = 0;
                      
                      if (posList != null && posList.length >= 2) {
                          dx = double.tryParse(posList[0].toString()) ?? 0.0;
                          dy = double.tryParse(posList[1].toString()) ?? 0.0;
                          
                          // [PIPE SCALING FIX]
                          // If type is pipe and we have a length, treat small values (<=1.0) as ratios
                          // Painter uses length/10 for pixels. Matches DrawingPainter line 988.
                          if (type == 'pipe' && length != null && dx.abs() <= 1.0 && dx != 0) {
                              dx = dx * (length / 10.0);
                              // print('DEBUG: Scaled Pipe Port X to $dx (Base: ${posList[0]}, Length: $length/10)');
                          } else if (type == 'stop_valve') {
                              dx = dx * 25.0; // Scale [-1, 1] to [-25, 25]
                          }
                      }
                      
                      // Orientation (Angle or Direction Vector)
                      double pAngle = 0;
                      if (p.containsKey('direction')) {
                          final dirList = p['direction'] as List?;
                          if (dirList != null && dirList.length >= 2) {
                              final dirX = double.tryParse(dirList[0].toString()) ?? 0.0;
                              final dirY = double.tryParse(dirList[1].toString()) ?? 0.0;
                              
                              if (dirX > 0) pAngle = 0;
                              else if (dirX < 0) pAngle = 180;
                              else if (dirY > 0) pAngle = 90;
                              else if (dirY < 0) pAngle = 270;
                          }
                      }
                      
                      localPoints.add(ConnectionPoint(
                          Offset(dx, dy), 
                          p['gender'] ?? 'unknown',
                          typeStr: p['type'] ?? 'unknown',
                          size: p['size']?.toString(),
                          angle: pAngle,
                      ));
                  }
              }
              usedExplicitPorts = true;
          } else {
             // Fallback
          }
       }
       
       // [SAFETY PATCH]
       // If DB returned ports but they are all (0,0), force fallback.
       if (usedExplicitPorts && localPoints.isNotEmpty && (type == 'socket' || type == 'elbow' || type == 'tee')) {
           final isZero = localPoints.every((p) => p.position.dx == 0 && p.position.dy == 0);
           if (isZero) {
               print('DEBUG: Detected ZERO coordinates for $type! Forcing fallback.');
               localPoints.clear();
               usedExplicitPorts = false; 
           }
       }

       if (!usedExplicitPorts) {
          // Extract size
          String? size;
          if (properties != null && properties.containsKey('size')) {
              size = properties['size']?.toString();
          }

          // Hardcoded Fallback
          if (type == 'pipe') {
             double halfLen = 25.0;
             if (length != null) halfLen = (length / 10.0) / 2.0;

             // Port 0 (Left end)
             localPoints.add(ConnectionPoint(Offset(-halfLen, 0), 'male', typeStr: 'male', angle: 180, size: size));
             // Port 1 (Right end)
             localPoints.add(ConnectionPoint(Offset(halfLen, 0), 'male', typeStr: 'male', angle: 0, size: size));
             
          } else if (type == 'socket' || type == 'reducing_socket') {
             // For Reducing Socket, assume P0 is primary, P1 is secondary.
             // If type is standard socket, both are primarySize (which is main size).
             localPoints.add(ConnectionPoint(const Offset(-20, 0), 'female', typeStr: 'female', angle: 180, size: primarySize));
             localPoints.add(ConnectionPoint(const Offset(20, 0), 'female', typeStr: 'female', angle: 0, size: secondarySize));
             
          } else if (type == 'elbow') {
             // Dynamic Elbow Logic:
             // ...
             double bend = -90.0;
             if (properties != null && properties.containsKey('bend')) {
                 bend = (properties['bend'] as num?)?.toDouble() ?? -90.0;
             }
             
             final radius = 25.0; 
             
             final rad = bend * 3.14159 / 180.0;
             // ...
             
             // P0 (Left, Fixed)
             localPoints.add(ConnectionPoint(Offset(-radius, 0), 'female', typeStr: 'female', angle: 180, size: size));
             
             // P1
             double cosVal = 0;
             double sinVal = 0;
             double b = bend % 360;
             if (b < 0) b += 360;
             
             // Simple Trigonometry Fallback for P1 position 
             // Using math directly for precision
             final preciseRad = bend * math.pi / 180.0;
             cosVal = math.cos(preciseRad); // Reuse existing double variable
             sinVal = math.sin(preciseRad); // Reuse existing double variable

             localPoints.add(ConnectionPoint(
                 Offset(radius * cosVal, radius * sinVal), 
                 'female', 
                 typeStr: 'female', 
                 angle: b, 
                 size: size
             ));
          } else if (type == 'valve') {
             // Valve (Reverse Check)
             // Left: Parallel Male (gmale) at -25
             localPoints.add(ConnectionPoint(const Offset(-25, 0), 'male', typeStr: 'gmale', angle: 180, size: size));
             
             // Right: Parallel Female (gfemale) at +21 (Deep inside box)
             localPoints.add(ConnectionPoint(const Offset(21, 0), 'female', typeStr: 'gfemale', angle: 0, size: size));
          } else if (type == 'stop_valve') {
             // Stop Valve (Parallel Male x Parallel Male)
             // Symmetrical.
             // Left: Male Thread (-25)
             localPoints.add(ConnectionPoint(const Offset(-25, 0), 'male', typeStr: 'gmale', angle: 180, size: size));
             // Right: Male Thread (+25)
             localPoints.add(ConnectionPoint(const Offset(25, 0), 'male', typeStr: 'gmale', angle: 0, size: size));
          } else if (type == 'tee') {
             // Port 0 (Left/Entry) - Fixed
             // Updated to 20 to match visual width (40) and prevent overlap
             localPoints.add(ConnectionPoint(const Offset(-20, 0), 'female', typeStr: 'female', angle: 180, size: size));
             
             // Port 1 (Right/Extension) - Fixed
             localPoints.add(ConnectionPoint(const Offset(20, 0), 'female', typeStr: 'female', angle: 0, size: size));
             
             // Port 2 (Branch) - Dynamic based on bend
             double bend = -90.0; // Default UP
             if (properties != null && properties.containsKey('bend')) {
                 bend = (properties['bend'] as num?)?.toDouble() ?? -90.0;
             }
             
             // Radius for branch
             // Updated to 20 to match visual length
             final radius = 20.0; 
             
             double rad = bend * math.pi / 180.0;
             double bx = radius * math.cos(rad);
             double by = radius * math.sin(rad);
             
             // Branch Angle aligns with bend
             localPoints.add(ConnectionPoint(Offset(bx, by), 'female', typeStr: 'female', angle: bend, size: size));
             
          } else if (type == 'cap') {
             localPoints.add(ConnectionPoint(const Offset(0, 0), 'female', typeStr: 'female', angle: 180, size: size));
          } else if (type == 'eras_male') {
             // Eras Male: One side Pipe Male (connects to Socket), One side Taper Male Thread.
             localPoints.add(ConnectionPoint(const Offset(-20, 0), 'male', typeStr: 'male', angle: 180, size: size));
             localPoints.add(ConnectionPoint(const Offset(20, 0), 'male', typeStr: 'r', angle: 0, size: size)); 
          } else if (type == 'eras_female') {
             // Eras Female: One side Pipe Male (connects to Socket), One side Parallel Female Thread.
             // Updated CP to 16 to match shorter visual
             localPoints.add(ConnectionPoint(const Offset(-20, 0), 'male', typeStr: 'male', angle: 180, size: size));
             localPoints.add(ConnectionPoint(const Offset(16, 0), 'female', typeStr: 'gfemale', angle: 0, size: size));
          } else if (type == 'shimoku') {
             // Shimoku: Eras Female minus middle Nut. Joined.
             // P1: Female (Right, shifted deep to -4 for 10mm insertion into 12mm cup)
             // Visual (-6 to 6). CP at -4. Thread (Length 10) will go -4 to 6. Fits perfectly.
             localPoints.add(ConnectionPoint(const Offset(-20, 0), 'male', typeStr: 'male', angle: 180, size: size));
             localPoints.add(ConnectionPoint(const Offset(-4, 0), 'female', typeStr: 'gfemale', angle: 0, size: size));
          } else if (type == 'eras_meter') {
             // Eras Meter: Pipe Male -> Nut -> Thin -> Parallel Female (longer)
             // CP at 12 (Base of thread) to allow overlap with Male Thread (Visual ends at 22)
             localPoints.add(ConnectionPoint(const Offset(-20, 0), 'male', typeStr: 'male', angle: 180, size: size));
             localPoints.add(ConnectionPoint(const Offset(12, 0), 'female', typeStr: 'gfemale', angle: 0, size: size));
          } else if (type == 'meter') {
             // Water Meter: Parallel Male Thread on both sides
             // Size: 50mm width (-25 to 25)? 
             // Using 50 width.
             localPoints.add(ConnectionPoint(const Offset(-25, 0), 'male', typeStr: 'gmale', angle: 180, size: size));
             localPoints.add(ConnectionPoint(const Offset(25, 0), 'male', typeStr: 'gmale', angle: 0, size: size));
          }
      }

      return localPoints.map((p) => _rotatePoint(p, rotation)).toList();
  }

  ConnectionPoint _rotatePoint(ConnectionPoint p, double rotation) {
      if (rotation == 0) return p;

      final x = p.position.dx;
      final y = p.position.dy;
      
      final nx = x * _cos(rotation) - y * _sin(rotation);
      final ny = x * _sin(rotation) + y * _cos(rotation);
      
      final nAngle = (p.angle + rotation) % 360; 
      
      return ConnectionPoint(Offset(nx, ny), p.gender, typeStr: p.typeStr, size: p.size, angle: nAngle);
  }
  


  double _cos(double deg) {
      if (deg == 0 || deg == 360) return 1;
      if (deg == 90) return 0;
      if (deg == 180) return -1;
      if (deg == 270) return 0;
      return math.cos(deg * math.pi / 180.0);
  }
  
  double _sin(double deg) {
      if (deg == 0 || deg == 360) return 0;
      if (deg == 90) return 1;
      if (deg == 180) return 0;
      if (deg == 270) return -1;
      return math.sin(deg * math.pi / 180.0);
  }
  
  String normalizeSize(String size) {
      return size.replaceAll('Φ', '').replaceAll('mm', '').trim();
  }

  // Public check for UI Size buttons
  bool isSizeCompatible(String sizeCandidate) {
      if (state.activeConnectionPoint == null) return true;
      final targetSize = state.activeConnectionPoint!.size;
      if (targetSize == null || targetSize.isEmpty) return true;
      
      final s1 = normalizeSize(targetSize);
      final s2 = normalizeSize(sizeCandidate);
      
      // Support Reducing Fittings (AxB)
      if (s2.contains('x')) {
          final parts = s2.split('x');
          for (final p in parts) {
               if (normalizeSize(p) == s1) return true;
          }
      }
      
      return s1 == s2;
  }

  bool _isCompatible(ConnectionPoint p1, ConnectionPoint p2) {
      // 1. Size Check (Normalized)
      if (p1.size != null && p2.size != null && p1.size!.isNotEmpty && p2.size!.isNotEmpty) {
          final s1 = normalizeSize(p1.size!);
          final s2 = normalizeSize(p2.size!);
          if (s1 != s2) return false;
      }

      // 2. Gender Check (Basic) - Male/Male or Female/Female is always wrong (except Flange maybe)
      final g1 = p1.gender.toLowerCase();
      final g2 = p2.gender.toLowerCase();
      if (g1 == 'male' && g2 == 'male') return false;
      if (g1 == 'female' && g2 == 'female') return false;
      
      // 3. Detailed Type Check
      // Define Groups
      final t1 = p1.typeStr?.toLowerCase() ?? g1;
      final t2 = p2.typeStr?.toLowerCase() ?? g2;
      
      // Function to check if a type is Glue type
      bool isGlue(String t) => ['male', 'female'].contains(t);
      
      // Function to check if a type is Thread type
      bool isThread(String t) => ['r', 'rc', 'tsr', 'tsrc', 'gmale', 'gfemale', 'pmale', 'pfemale'].contains(t);

      // Rule: Glue cannot connect to Thread
      if (isGlue(t1) && isThread(t2)) return false;
      if (isThread(t1) && isGlue(t2)) return false;
      
      // Rule: Poly cannot connect to non-Poly Thread (simplified)
      bool isPoly(String t) => ['pmale', 'pfemale'].contains(t);
      if (isPoly(t1) != isPoly(t2)) {
          // If one is poly and other is thread but not poly -> False
          if (isPoly(t1) && isThread(t2)) return false;
          if (isThread(t1) && isPoly(t2)) return false;
      }
      
      // Explicit Allow: Parallel Male <-> Parallel Female
      if ((t1 == 'gmale' && t2 == 'gfemale') || (t1 == 'gfemale' && t2 == 'gmale')) return true;

      // Rule: Thread Compatibility (Strict)
      // gmale (Parallel Male) can ONLY connect to gfemale (Parallel Female)
      if (t1 == 'gmale' && t2 != 'gfemale') return false;
      if (t2 == 'gmale' && t1 != 'gfemale') return false;

      // gfemale (Parallel Female) can ONLY connect to gmale (Parallel Male)
      if (t1 == 'gfemale' && t2 != 'gmale') return false;
      if (t2 == 'gfemale' && t1 != 'gmale') return false;

      // r (Taper Male) can connect to: rc (Taper Female), tsrc (Faucet Socket), gfemale (Parallel Female - sometimes)
      // For this app, let's allow r <-> rc, tsrc, gfemale
      // And r <-> socket (female glue) is blocked by "Glue vs Thread" rule above.

      
      return true;
  }
  
  // Public method to check if a new part is compatible with ANY open point in current selection/drawing
  bool checkCompatibilityForPart(MaterialMaster part) {
      if (state.activeConnectionPoint == null) {
          // If no point selected, everything is compatible (can be placed freely)
          return true;
      }

      final targetPoint = state.activeConnectionPoint!;
      
      // Get potential connection points of the NEW part
      // We must correctly derive the type, as 'connectionRules' might be empty for standard parts (Pipe, Socket, etc.)
      final type = _deriveType(part);
      
      // We assume default rotation (0) for checking
      final newPoints = _getPointsFromRulesOrType(
          part.connectionRules, 
          type, 
          0
      );
      
      for (final newP in newPoints) {
          // Check reverse compatibility (New -> Target) AND (Target -> New)
          if (_isCompatible(newP, targetPoint)) {
              return true;
          }
      }
      
      return false;
  }

  void handleTap(Offset tapPos, List<MaterialMaster> allMaterials) {
    // 1. Search for Pipe to trigger MC Union (Sleeve) flow
    DrawingElement? targetPipe;
    double minDist = 30.0;
    
    for (final el in state.elements) {
        if (el.type != 'pipe') continue;
        
        final dx = tapPos.dx - el.x;
        final dy = tapPos.dy - el.y;
        final rad = el.rotation * math.pi / 180.0;
        
        final localX = dx * math.cos(-rad) - dy * math.sin(-rad);
        final localY = dx * math.sin(-rad) + dy * math.cos(-rad);
        
        final len = (el.properties['length'] as num?)?.toDouble() ?? 1000.0;
        final halfLen = (len / 10.0) / 2.0;

        if (localX.abs() <= halfLen + 5 && localY.abs() <= 20.0) {
            if (localY.abs() < minDist) {
                minDist = localY.abs();
                targetPipe = el;
            }
        }
    }

    if (targetPipe != null) {
        final pipeSize = targetPipe.properties['size'] as String?;
        if (pipeSize != null) {
            final normalizedSize = normalizeSize(pipeSize);
            // Search for MC Union in allMaterials
            final mcUnion = allMaterials.cast<MaterialMaster?>().firstWhere(
                (m) => (m!.name.contains('MCユニオン') || m.name.toLowerCase().contains('mc union')) && normalizeSize(m.size) == normalizedSize,
                orElse: () => null
            );
            
            if (mcUnion != null) {
                // Determine snap position (same logic as ghost update)
                final rad = targetPipe.rotation * math.pi / 180.0;
                final dx = tapPos.dx - targetPipe.x;
                final dy = tapPos.dy - targetPipe.y;
                final progress = dx * math.cos(-rad) - dy * math.sin(-rad);
                
                final snappedX = targetPipe.x + progress * math.cos(rad);
                final snappedY = targetPipe.y + progress * math.sin(rad);

                state = state.copyWith(
                    selectedPart: mcUnion,
                    selectedSize: normalizedSize,
                    lastRegularConnectionPoint: state.activeConnectionPoint ?? state.lastRegularConnectionPoint,
                    activeConnectionPoint: null, // Clear active point while in sleeve mode
                    ghostPosition: Offset(snappedX, snappedY),
                    currentRotation: targetPipe.rotation,
                );
                return; // Handled
            }
        }
    }

    // 2. Existing rotation/tap logic
    for (final element in state.elements.reversed) {
          final title = element.properties['name'] ?? '';
          final type = _deriveTypeFromName(title) == 'unknown' ? element.type : _deriveTypeFromName(title);

          if (type == 'elbow') { 
             final dist = (Offset(element.x, element.y) - tapPos).distance;
             if (dist < 50.0) {
                 rotateElement(element.id, 45);
                 return; // Handled
             }
          }
      }
      
      // If we clicked elsewhere, we might want to change the active connection point
      // (Implementation of direct point selection could be here, but for now 
      // we assume the user might have tapped a point that re-triggered selection sync)
      syncSelection(allMaterials);
  }

  void rotateElement(String elementId, double angleDelta) {
      final idx = state.elements.indexWhere((e) => e.id == elementId);
      if (idx == -1) return;

      final element = state.elements[idx];
      
      // If Elbow, we change the 'bend' property instead of global rotation
      // This keeps the Entry aligned and rotates only the Exit
      if (element.type == 'elbow') {
           double currentBend = (element.properties['bend'] as num?)?.toDouble() ?? -90.0;
           double newBend = (currentBend + angleDelta) % 360;
           
           print('DEBUG: Rotating Elbow ${element.id}. Old: $currentBend, New: $newBend');
           
           final newProps = Map<String, dynamic>.from(element.properties);
           newProps['bend'] = newBend;
           
           final updatedElement = element.copyWith(properties: newProps);
           
           final newElements = List<DrawingElement>.from(state.elements);
           newElements[idx] = updatedElement;

           state = state.copyWith(elements: newElements);
           
           if (element.id == state.lastElementId) {
               _recalculateActivePointForLastElement(updatedElement);
           }
      } else {
          // Standard rotation for other elements
          final newRotation = (element.rotation + angleDelta) % 360;
          final updatedElement = element.copyWith(rotation: newRotation);
          
          final newElements = List<DrawingElement>.from(state.elements);
          newElements[idx] = updatedElement;

          state = state.copyWith(elements: newElements);
          
          if (element.id == state.lastElementId) {
               _recalculateActivePointForLastElement(updatedElement);
          }
      }
  }

  void _recalculateActivePointForLastElement(DrawingElement last) {
       dynamic rules = last.properties['connection_rules'] ?? {};
       String type = last.type;
       double len = (last.properties['length'] as num?)?.toDouble() ?? 1000.0;
       
       final rawPoints = _getPointsFromRulesOrType(
           rules, 
           type, 
           0, 
           length: len, 
           properties: last.properties // Pass properties (includes bend)
       );
       
       if (rawPoints.length > 1) {
           ConnectionPoint rawExit = rawPoints[1]; // Default (Legacy)

           // Smart Detection for 2-port elements (Reversible Support)
           if (rawPoints.length == 2 && state.elements.length > 1) {
                final prev = state.elements[state.elements.length - 2];
                final prevCenter = Offset(prev.x, prev.y);
                final currentCenter = Offset(last.x, last.y);
                
                final p0Global = currentCenter + _rotatePoint(rawPoints[0], last.rotation).position;
                final p1Global = currentCenter + _rotatePoint(rawPoints[1], last.rotation).position;
                
                final d0 = (p0Global - prevCenter).distance;
                final d1 = (p1Global - prevCenter).distance;
                
                // Exit should be furthest from previous element
                if (d0 > d1) {
                    rawExit = rawPoints[0];
                } else {
                    rawExit = rawPoints[1];
                }
           }
           final rotatedExit = _rotatePoint(rawExit, last.rotation);
           
           final globalPos = Offset(last.x, last.y) + rotatedExit.position;
           final globalAngle = (rawExit.angle + last.rotation) % 360;
           
           final nextActive = ConnectionPoint(globalPos, rawExit.gender, typeStr: rawExit.typeStr, size: rawExit.size, angle: globalAngle);
           
           // Restore Bend State if Elbow
           double? restoredBend;
           if (type == 'elbow' && last.properties['bend'] != null) {
              restoredBend = (last.properties['bend'] as num).toDouble();
           }
           
           state = state.copyWith(
              activeConnectionPoint: nextActive,
              currentBend: restoredBend ?? state.currentBend // Restore bend if found
           );
           _syncSelectedSizeWithActivePoint();
           _autoUpdateGhost();
       }
  }

  String _deriveTypeFromName(String name) {
    // Specific Shape Checks FIRST
    if (name.contains('MCユニオン') || name.contains('mc union')) return 'mc_union';
    if (name.contains('エルボ') || name.contains('Elbow')) return 'elbow';
    if (name.contains('チーズ') || name.contains('Tee')) return 'tee';
    if (name.contains('キャップ') || name.contains('Cap')) return 'cap';
    
    // Reducing Socket Check
    if (name.contains('異径ソケット') || name.contains('Reducing Socket')) return 'reducing_socket';
    
    if (name.contains('ソケット') || name.contains('Socket')) return 'socket';
    
    // Eras Check (Case Insensitive)
    final lowerName = name.toLowerCase();
    if (name.contains('エラス') || lowerName.contains('eras')) {
        if (name.contains('メーター') || lowerName.contains('meter')) return 'eras_meter';
        if (name.contains('メス') || lowerName.contains('female')) return 'eras_female';
        return 'eras_male';
    }
    
    // Stop Valve Check (Prioritized)
    if (name.contains('止水') || name.contains('Stop Valve')) return 'stop_valve';

    // Valve Check
    if (name.contains('逆止付') || name.contains('バルブ') || lowerName.contains('valve')) return 'valve';

    // Pipe Checks LAST
    if (name.contains('パイプ') || name.contains('直管') || name.contains('Pipe')) return 'pipe';
    if (name.startsWith('HIVP') || name.startsWith('VP')) return 'pipe'; 

    return 'unknown';
  }

  Future<void> saveDrawing(int projectId) async {
    final repository = ref.read(drawingRepositoryProvider);
    await repository.saveDrawing(
      projectId: projectId,
      elements: state.elements,
    );
  }

  // --- Auto-Label Logic ---
  void updateLabelPosition(String elementId, Offset newLabelWorldPos) {
      final idx = state.elements.indexWhere((e) => e.id == elementId);
      if (idx == -1) return;
      
      final element = state.elements[idx];
      // Convert World Pos back to Relative Offset
      final newRelative = newLabelWorldPos - Offset(element.x, element.y);
      
      final updated = element.copyWith(labelX: newRelative.dx, labelY: newRelative.dy);
      
      final newElements = List<DrawingElement>.from(state.elements);
      newElements[idx] = updated;
      state = state.copyWith(elements: newElements);
  }
  
  void updateLabelText(String elementId, String newText) {
      final idx = state.elements.indexWhere((e) => e.id == elementId);
      if (idx == -1) return;
      
      final element = state.elements[idx];
      final updated = element.copyWith(labelText: newText);
      
      final newElements = List<DrawingElement>.from(state.elements);
      newElements[idx] = updated;
      state = state.copyWith(elements: newElements);
  }

  // --- Enhanced Auto-Label Logic ---
  // Re-run label placement for ALL elements to resolve overlaps
  // --- Enhanced Auto-Label Logic ---
  
  // Estimate dimensions. Approx 12px per char width, 20px height.
  // Add margin!
  Rect _estimateLabelRect(DrawingElement el) {
      // Logic duplicated from Painter (roughly)
      String text = el.labelText ?? '';
      if (text.isEmpty) {
           final rawName = el.properties['name'] ?? '';
           final size = el.properties['size'] ?? '';
           text = '$rawName $size';
      }
      
      final width = text.length * 12.0 + 20.0; // Margin
      final height = 30.0;
      
      // labelX/Y is relative to element.
      // But rect should be relative to element Center + Offset?
      // No, for Collision checking we need WORLD coordinates usually.
      // But helper uses (elX, elY).
      return Rect.fromCenter(center: Offset(0,0), width: width, height: height);
  }

  // Re-run label placement for ALL elements to resolve overlaps
  // Iterative Solver
  void _rebalanceLabels(List<DrawingElement> elements) {
      final newElements = List<DrawingElement>.from(elements);
      bool anyChanged = false;
      
      // Max iterations to solve chain reactions
      int iterations = 0;
      const maxIterations = 5;
      
      while (iterations < maxIterations) {
          bool changedThisLoop = false;
          
          for (int i = 0; i < newElements.length; i++) {
              final el = newElements[i];
              if (el.labelX == null || el.labelY == null) continue;
              
              if (_checkLabelCollision(el.x, el.y, Offset(el.labelX!, el.labelY!), newElements, ignoreId: el.id, subjectElement: el)) {
                  // Colliding! Find new spot.
                  final newPos = _calculateAutoLabelPosition(el.x, el.y, newElements, ignoreId: el.id, subjectElement: el);
                  if (newPos != Offset(el.labelX!, el.labelY!)) {
                      newElements[i] = el.copyWith(labelX: newPos.dx, labelY: newPos.dy);
                      changedThisLoop = true;
                      anyChanged = true;
                  }
              }
          }
          
          if (!changedThisLoop) break; // Stable
          iterations++;
      }
      
      if (anyChanged) {
          state = state.copyWith(elements: newElements);
      }
  }

  Offset _calculateAutoLabelPosition(double elX, double elY, List<DrawingElement> existingElements, {String? ignoreId, DrawingElement? subjectElement}) {
    // 1. Standard Candidates
    final candidates = [
      const Offset(30, -30), // Top-Right (Preferred)
      const Offset(-30, -30), // Top-Left
      const Offset(30, 30),   // Bottom-Right
      const Offset(-30, 30),  // Bottom-Left
      const Offset(0, -50),   // Top
      const Offset(0, 50),    // Bottom
      const Offset(50, 0),    // Right
      const Offset(-50, 0),   // Left
    ];

    for (final offset in candidates) {
        if (!_checkLabelCollision(elX, elY, offset, existingElements, ignoreId: ignoreId, subjectElement: subjectElement)) {
            return offset;
        }
    }
    
    // 2. Aggressive Expansion (Spiral out)
    // If standard fail, try larger radii
    for (double r = 60; r <= 150; r += 20) {
        for (double angle = 0; angle < 360; angle += 45) {
             final rad = angle * 3.14159 / 180;
             final offset = Offset(math.cos(rad) * r, math.sin(rad) * r);
             if (!_checkLabelCollision(elX, elY, offset, existingElements, ignoreId: ignoreId, subjectElement: subjectElement)) {
                return offset;
            }
        }
    }
    
    return candidates[0]; // Give up, return default
  }

  bool _checkLabelCollision(double elX, double elY, Offset labelOffset, List<DrawingElement> elements, {String? ignoreId, DrawingElement? subjectElement}) {
      final labelCenter = Offset(elX, elY) + labelOffset;
      
      // Use dynamic size if possible
      double width = 80;
      double height = 30;
      if (subjectElement != null) {
          final r = _estimateLabelRect(subjectElement);
          width = r.width;
          height = r.height;
      }
      
      final labelRect = Rect.fromCenter(center: labelCenter, width: width, height: height);
      final myLineStart = Offset(elX, elY);
      final myLineEnd = labelCenter;
      final bool hasLeaderLine = subjectElement?.type != 'pipe'; // Pipes don't have lines

      for (final el in elements) {
          if (el.id == ignoreId) continue;

          // 1. Check Collision with Elements (40x40)
          final elRect = Rect.fromCenter(center: Offset(el.x, el.y), width: 40, height: 40);
          if (labelRect.overlaps(elRect)) return true;
          
          // Line Intersects Element? (Optional, maybe too strict? But good for clarity)
          if (hasLeaderLine && _lineIntersectsRect(myLineStart, myLineEnd, elRect)) return true;

          // 2. Check Collision with Other Labels
          if (el.labelX != null && el.labelY != null) {
               final otherLabelCenter = Offset(el.x + el.labelX!, el.y + el.labelY!);
               // Estimate other label size!
               double otherW = 80;
               double otherH = 30;
               final r = _estimateLabelRect(el);
               otherW = r.width;
               otherH = r.height;

               final otherLabelRect = Rect.fromCenter(center: otherLabelCenter, width: otherW, height: otherH);
               
               // A. Box vs Box
               if (labelRect.overlaps(otherLabelRect)) return true;
               
               // B. My Line vs Other Box
               if (hasLeaderLine && _lineIntersectsRect(myLineStart, myLineEnd, otherLabelRect)) return true;
               
               // C. Other Line vs My Box
               // Only if other is not a pipe
               if (el.type != 'pipe') {
                   final otherLineStart = Offset(el.x, el.y);
                   final otherLineEnd = otherLabelCenter;
                   if (_lineIntersectsRect(otherLineStart, otherLineEnd, labelRect)) return true;
               }
          }
      }
      return false;
  }
  
  // Cohen-Sutherland or simple segment overlap check
  bool _lineIntersectsRect(Offset p1, Offset p2, Rect rect) {
      // 1. Check if potential overlap exists (Bounding Box)
      final lineRect = Rect.fromPoints(p1, p2);
      if (!lineRect.overlaps(rect)) return false;
      
      // 2. Check intersection with any of the 4 sides
      final rLeft = Offset(rect.left, rect.top);
      final rRight = Offset(rect.right, rect.top); // Top Edge?
      // Actually easier:
      // Top: (left, top) -> (right, top)
      // Bottom: (left, bottom) -> (right, bottom)
      // Left: (left, top) -> (left, bottom)
      // Right: (right, top) -> (right, bottom)
      
      // Segment P1-P2
      return _itemsIntersect(p1, p2, Offset(rect.left, rect.top), Offset(rect.right, rect.top)) ||
             _itemsIntersect(p1, p2, Offset(rect.left, rect.bottom), Offset(rect.right, rect.bottom)) ||
             _itemsIntersect(p1, p2, Offset(rect.left, rect.top), Offset(rect.left, rect.bottom)) ||
             _itemsIntersect(p1, p2, Offset(rect.right, rect.top), Offset(rect.right, rect.bottom));
  }
  
  bool _itemsIntersect(Offset a1, Offset a2, Offset b1, Offset b2) {
      // Vector cross product method
      double cross(Offset v1, Offset v2) => v1.dx * v2.dy - v1.dy * v2.dx;
      
      final v = a2 - a1;
      final w = b2 - b1;
      
      final d = cross(v, w);
      if (d == 0) return false; // Parallel
      
      final r = b1 - a1;
      final t = cross(r, w) / d;
      final u = cross(r, v) / d;
      
      return t >= 0 && t <= 1 && u >= 0 && u <= 1;
  }

  void updateElementProperty(String id, String key, dynamic value) {
    state = state.copyWith(
      elements: state.elements.map((el) {
        if (el.id == id) {
          final newProps = Map<String, dynamic>.from(el.properties);
          newProps[key] = value;
          return el.copyWith(properties: newProps);
        }
        return el;
      }).toList(),
    );
     _saveDebouncer?.cancel();
    _saveDebouncer = Timer(const Duration(seconds: 1), _saveDrawing);
  }

  void updateAllFontSize(double newSize) {
    state = state.copyWith(
      elements: state.elements.map((el) {
          final newProps = Map<String, dynamic>.from(el.properties);
          newProps['fontSize'] = newSize;
          return el.copyWith(properties: newProps);
      }).toList(),
    );
    _saveDebouncer?.cancel();
    _saveDebouncer = Timer(const Duration(seconds: 1), _saveDrawing);
  }

  void _saveDrawing() async {
      // TODO: Implement Save
      // We need valid projectId here. 
      // For now, we will just print.
      print('Auto-saving... (Implementation Pending: ProjectID needed)');
      // if (state.projectId != null) {
      //    await _repository.saveDrawing(state.projectId!, state.elements);
      // }
  }
}

