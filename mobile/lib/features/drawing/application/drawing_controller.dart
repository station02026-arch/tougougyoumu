import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';
import '../domain/drawing_element.dart';
import '../domain/connection_point.dart'; // Added
import '../data/drawing_repository.dart';
import 'drawing_state.dart';
import 'dart:math' as math;

import '../../masters/domain/material_master.dart';

part 'drawing_controller.g.dart';

@riverpod
class DrawingController extends _$DrawingController {
  @override
  DrawingState build() {
    return const DrawingState();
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
    state = state.copyWith(selectedCategory: category);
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
            state = state.copyWith(currentBend: newBend);
            print('DEBUG: Tapped Elbow Button again. Next Bend: $newBend');
        } else if (type == 'tee') { // If same tee is selected, rotate its branch
            double newBend = (state.currentBend + 45) % 360; // Rotate by 45 degrees for tee
            state = state.copyWith(currentBend: newBend);
            print('DEBUG: Tapped Tee Button again. Next Bend: $newBend');
        }
    } else {
        // New part selection, reset bend
        // Default Bend: Elbow=-90 (Up), Tee=-90 (Up)
        state = state.copyWith(
            selectedPart: part, 
            currentBend: -90.0,
            selectedSize: normalizeSize(part.size), // Sync size
            selectedCategory: part.category, // Sync category
        );
    }
    _autoUpdateGhost();
  }

  void setLength(double length) {
    state = state.copyWith(selectedLength: length);
    _autoUpdateGhost();
  }

  void undo() {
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
        activeConnectionPoint: null // Will be updated below
    );
    
    if (newElements.isNotEmpty) {
        _recalculateActivePointForLastElement(newElements.last); // This updates activeConnectionPoint in state
    }
    _syncSelectedSizeWithActivePoint();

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
  void updateGhostPosition(Offset? position) {
     // In sequential mode, we ignore manual dragging for placement.
     // We only update if it acts as a trigger, calling auto logic.
     _autoUpdateGhost();
  }
  
  void placeElement(List<MaterialMaster> allMaterials) {
    if (state.ghostPosition == null || state.selectedPart == null) return;

    final part = state.selectedPart!;
    final typeBase = _deriveType(part); 
    
    // Create new element
    final newElement = DrawingElement(
      id: const Uuid().v4(),
      type: typeBase,
      x: state.ghostPosition!.dx,
      y: state.ghostPosition!.dy,
      rotation: state.currentRotation,
      properties: {
        'category': state.selectedCategory,
        'size': state.selectedSize,
        'material_id': part.id,
        'name': part.name,
        'length': state.selectedLength,
        'shape_data': part.shapeData,
        'connection_rules': part.connectionRules,
        'bend': state.currentBend, // Save current bend state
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

    state = state.copyWith(
      elements: [...state.elements, newElement],
      lastElementId: newElement.id,
      activeConnectionPoint: nextActive,
      ghostPosition: null, // Reset ghost after placement
    );

    // Auto-update Selected Size/Category/Part to match the NEWLY set Active Point
    syncSelection(allMaterials);
    
    // Immediately update ghost for the *next* step
    _autoUpdateGhost();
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

     if (part.connectionRules['shape_type'] != null) return part.connectionRules['shape_type'];
     
     // Specific Shapes First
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
  List<ConnectionPoint> _getPointsFromRulesOrType(dynamic rules, String type, double rotation, {double? length, Map<String, dynamic>? properties}) {
       final List<ConnectionPoint> localPoints = [];
       
       // If rules has explicit ports definitions, use them IF they have geometry!
       bool usedExplicitPorts = false;
       if (rules != null && rules is Map && rules.containsKey('ports')) {
          final ports = rules['ports'] as List;
          // Check if the FIRST port has position data. If not, assume all lack it.
          bool hasGeometry = false;
          if (ports.isNotEmpty && ports[0] is Map && (ports[0] as Map).containsKey('position')) {
              hasGeometry = true;
          }

          if (hasGeometry) {
              for (var p in ports) {
                  if (p is Map) {
                      // Position
                      final posList = p['position'] as List?;
                      double dx = 0;
                      double dy = 0;
                      if (posList != null && posList.length >= 2) {
                          dx = double.tryParse(posList[0].toString()) ?? 0.0;
                          dy = double.tryParse(posList[1].toString()) ?? 0.0;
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
             
          } else if (type == 'socket') {
             localPoints.add(ConnectionPoint(const Offset(-20, 0), 'female', typeStr: 'female', angle: 180, size: size));
             localPoints.add(ConnectionPoint(const Offset(20, 0), 'female', typeStr: 'female', angle: 0, size: size));
             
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
      // Find element at this position
      // ... (Existing rotation logic) ...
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
           final rawExit = rawPoints[1]; 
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
    if (name.contains('エルボ') || name.contains('Elbow')) return 'elbow';
    if (name.contains('チーズ') || name.contains('Tee')) return 'tee';
    if (name.contains('キャップ') || name.contains('Cap')) return 'cap';
    if (name.contains('ソケット') || name.contains('Socket')) return 'socket';
    
    // Eras Check (Case Insensitive)
    final lowerName = name.toLowerCase();
    if (name.contains('エラス') || lowerName.contains('eras')) {
        if (name.contains('メーター') || lowerName.contains('meter')) return 'eras_meter';
        if (name.contains('メス') || lowerName.contains('female')) return 'eras_female';
        return 'eras_male';
    }
    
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
}

