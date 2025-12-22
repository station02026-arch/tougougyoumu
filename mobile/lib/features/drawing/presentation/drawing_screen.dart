import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/drawing_controller.dart';
import '../application/drawing_state.dart';
import '../domain/drawing_element.dart';
import '../../projects/domain/project.dart';

import 'dart:math' as math;

import '../../masters/data/master_repository.dart';
import '../../masters/domain/material_master.dart';

class DrawingScreen extends ConsumerStatefulWidget {
  final Project project;

  const DrawingScreen({super.key, required this.project});

  @override
  ConsumerState<DrawingScreen> createState() => _DrawingScreenState();
}

class _DrawingScreenState extends ConsumerState<DrawingScreen> {
  late TextEditingController _lengthController;

  @override
  void initState() {
    super.initState();
    _lengthController = TextEditingController();
  }

  @override
  void dispose() {
    _lengthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(drawingControllerProvider);
    final controller = ref.read(drawingControllerProvider.notifier);
    final materialsAsync = ref.watch(materialsProvider);

    // Sync controller text with state if needed (and not currently editing causing loop?)
    // Simple sync: If state changes and text doesn't match, update text.
    // To avoid cursor jump on every keystroke, checking parse value is safer.
    final currentVal = double.tryParse(_lengthController.text);
    if (currentVal != state.selectedLength) {
       // Only update if significantly different (e.g. init or external change)
       // But if user is typing "10", state is "10", text is "10".
       // If user types "10.", state is "10", text is "10.". 
       // We shouldn't overwrite "10." with "10".
       // So ONLY update if parsed value is different.
       // ALSO handle empty case.
       if (_lengthController.text.isEmpty && state.selectedLength == 1000.0) {
           _lengthController.text = '1000';
       } else if (currentVal != null && (currentVal - state.selectedLength).abs() > 0.1) {
           _lengthController.text = state.selectedLength.toInt().toString();
       }
    }

    // Check if direction is set
    if (state.drawingDirection == null) {
        return Scaffold(
            appBar: AppBar(title: Text('${widget.project.name} 図面エディタ')),
            body: Center(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                        Text('作図の開始方向を選択してください', style: Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 40),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                                ElevatedButton.icon(
                                    icon: const Icon(Icons.arrow_forward),
                                    label: const Text('左から右へ (→)'),
                                    style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(20)),
                                    onPressed: () {
                                        controller.setDirection(DrawingDirection.leftToRight);
                                    },
                                ),
                                const SizedBox(width: 20),
                                ElevatedButton.icon(
                                    icon: const Icon(Icons.arrow_back),
                                    label: const Text('右から左へ (←)'),
                                    style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(20)),
                                    onPressed: () {
                                        controller.setDirection(DrawingDirection.rightToLeft);
                                    },
                                ),
                            ],
                        )
                    ],
                ),
            ),
        );
    }
    
    // Calculate effective center offset for the VIRTUAL CANVAS
    const virtualSize = 5000.0;
    const centerOffset = Offset(virtualSize / 2, virtualSize / 2);

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.project.name} 図面エディタ'),
        actions: [
          IconButton(
            icon: const Icon(Icons.undo),
            onPressed: state.elements.isEmpty ? null : () {
                controller.undo();
            },
          ),
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: () async {
              try {
                await controller.saveDrawing(widget.project.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('保存しました')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('保存エラー: $e')),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              color: Colors.white,
              // Use InteractiveViewer for Panning/Zooming
              child: materialsAsync.when(
                  data: (materials) => _InteractiveCanvas(
                      state: state,
                      virtualSize: virtualSize,
                      centerOffset: centerOffset,
                      heroController: controller,
                      materials: materials, // Pass materials
                  ),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, __) => const SizedBox(),
              ),
            ),
          ),
          materialsAsync.when(
            data: (materials) => _buildControlPanel(ref, state, controller, materials),
            loading: () => const LinearProgressIndicator(),
            error: (err, stack) => Text('Error loading masters: $err'),
          ),
        ],
      ),
    );

  }

  Widget _buildControlPanel(
      WidgetRef ref, dynamic state, dynamic controller, List<MaterialMaster> materials) {
    
    // 0. Filter materials: Only show those with Drawing Master data (linked to a Drawing Master)
    final validMaterials = materials.where((m) => m.drawingMasterId != null).toList();

    // 1. Extract Categories from valid materials
    final categories = validMaterials.map((m) => m.category).toSet().toList();
    // Special Categories
    if (!categories.contains('量水器')) {
       categories.add('量水器');
    }

    
    // 2. Extract Sizes for selected Category
    List<String> sizes;
    if (state.selectedCategory == '量水器') {
        sizes = ['13', '20', '25', '30', '40', '50', '75', '100'];
    } else {
        sizes = validMaterials
            .where((m) => m.category == state.selectedCategory)
            .map((m) => m.size)
            .toSet()
            .toList();
    }

    // 3. Define Fixed Shapes
    List<Map<String, dynamic>> currentShapes;
    if (state.selectedCategory == '量水器') {
        currentShapes = [
            {'type': 'meter', 'label': '量水器', 'icon': Icons.speed}
        ];
    } else if (state.selectedCategory == 'バルブ') {
        currentShapes = [
            {'type': 'valve', 'label': '逆止付', 'icon': Icons.build}
        ];
    } else {
        currentShapes = [
          {'type': 'pipe', 'label': 'パイプ', 'icon': Icons.horizontal_rule},
          {'type': 'socket', 'label': 'ソケット', 'icon': Icons.check_box_outline_blank}, 
          {'type': 'elbow', 'label': 'エルボ', 'icon': Icons.turn_right}, // 90 deg
          {'type': 'tee', 'label': 'チーズ', 'icon': Icons.call_split},
          {'type': 'cap', 'label': 'キャップ', 'icon': Icons.stop_circle},
          {'type': 'eras_male', 'label': 'エラス(オス)', 'icon': Icons.settings_input_component},
          {'type': 'eras_female', 'label': 'エラス(メス)', 'icon': Icons.radio_button_checked},
          {'type': 'eras_meter', 'label': 'エラス(メーター)', 'icon': Icons.speed},
        ];
    }

    // Helper to find material for a shape
    MaterialMaster? findMaterialForShape(String type) {
        if (state.selectedCategory == '量水器' && type == 'meter') {
             // Generate Dummy Material
             final size = state.selectedSize ?? '20';
             return MaterialMaster(
                 id: -1 * DateTime.now().millisecondsSinceEpoch, 
                 name: '量水器 $size',
                 category: '量水器',
                 size: size,
                 drawingMasterId: -1, 
                 connectionRules: {'shape_type': 'meter'}, 
             );
        }

        final candidates = validMaterials.where((m) => 
            m.category == state.selectedCategory && 
            controller.isSizeCompatible(m.size)
        );
        
        // Simple heuristic matching
        for (final m in candidates) {
            if (_deriveTypeFromName(m.name) == type) return m;
        }
        // Fallback for simple names like "HIVP 20" which maps to Pipe
        if (type == 'pipe') {
           return candidates.firstOrNull; // Default to first available if no specific 'pipe' name found
        }
        return null;
    }
    
    // Check if current part is a pipe
    final isPipeSelected = state.selectedPart != null && _deriveTypeFromName(state.selectedPart!.name) == 'pipe';

    return Container(
      color: Colors.grey[100],
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Length Input (Visible only for Pipes)
          if (isPipeSelected) 
              Container(
                 padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                 color: Colors.white,
                 child: Row(
                     children: [
                         const Text('長さ(mm): ', style: TextStyle(fontWeight: FontWeight.bold)),
                         const SizedBox(width: 10),
                         Expanded(
                             child: Container(
                               decoration: BoxDecoration(
                                 color: Colors.grey[200],
                                 borderRadius: BorderRadius.circular(8),
                               ),
                               child: TextField(
                                 controller: _lengthController,
                                 keyboardType: TextInputType.number,
                                 decoration: const InputDecoration(
                                   border: InputBorder.none,
                                   contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                   isDense: true,
                                 ),
                                 onChanged: (val) {
                                   final d = double.tryParse(val);
                                   if (d != null) {
                                     controller.setLength(d);
                                   }
                                 },
                               ),
                             ),
                         ),
                     ],
                 ),
              ),

          // Row 1: Category
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: categories.map((cat) {
                return _buildSegmentButton(
                  label: cat,
                  isSelected: state.selectedCategory == cat,
                  onTap: () => controller.selectCategory(cat),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1),
          // Row 2: Size
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: sizes.map<Widget>((size) { // Add <Widget> type annotation
                final isAvailable = controller.isSizeCompatible(size);
                final isSelected = controller.normalizeSize(state.selectedSize) == controller.normalizeSize(size);
                return _buildSegmentButton(
                  label: size,
                  isSelected: isSelected,
                  isEnabled: isAvailable, 
                  onTap: isAvailable ? () => controller.selectSize(size) : null,
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1),
          // Row 3: Shape Buttons
          Container(
            height: 100,
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: () {
                        // 1. Enrich shapes with compatibility data
                        final shapesWithStatus = currentShapes.map((shape) { // Use currentShapes
                            final type = shape['type'] as String;
                            final material = findMaterialForShape(type);
                            
                            bool isCompatible = false;
                            bool hasMaterial = material != null;
                            
                            if (material != null) {
                                isCompatible = controller.checkCompatibilityForPart(material);
                            }
                            
                            return {
                                ...shape,
                                'isCompatible': isCompatible,
                                'hasMaterial': hasMaterial,
                                'material': material
                            };
                        }).toList();

                        // 2. Sort: Compatible first
                        shapesWithStatus.sort((a, b) {
                            final aComp = a['isCompatible'] as bool;
                            final bComp = b['isCompatible'] as bool;
                            if (aComp && !bComp) return -1;
                            if (!aComp && bComp) return 1;
                            
                            final aHas = a['hasMaterial'] as bool;
                            final bHas = b['hasMaterial'] as bool;
                            if (aHas && !bHas) return -1;
                            if (!aHas && bHas) return 1;
                            
                            return 0;
                        });

                        // 3. Render
                        return shapesWithStatus.map((shape) {
                            final label = shape['label'] as String;
                            final icon = shape['icon'] as IconData;
                            final isCompatible = shape['isCompatible'] as bool;
                            final material = shape['material'] as MaterialMaster?;
                        
                            // For Meter, always enabled if generated
                            // Check selected
                            final isSelected = state.selectedPart != null && state.selectedPart?.id == (shape['material'] as MaterialMaster?)?.id;
                            
                            final hasMaterial = shape['hasMaterial'] as bool;
                            // Material declared above at line 383
                            
                            // Determine if button should be enabled
                            // Must have material AND be compatible
                            final isEnabled = hasMaterial && isCompatible;

                            return GestureDetector(
                                onTap: isEnabled ? () {
                                    if (material != null) {
                                        controller.selectPart(material);
                                    }
                                } : null,
                                child: Container(
                                    width: 70,
                                    margin: const EdgeInsets.symmetric(horizontal: 4),
                                    decoration: BoxDecoration(
                                        color: isSelected ? Colors.blue[100] : (isEnabled ? Colors.transparent : Colors.grey[200]), // Visual Cue for disabled
                                        borderRadius: BorderRadius.circular(8),
                                        border: isSelected ? Border.all(color: Colors.blue, width: 2) : Border.all(color: isEnabled ? Colors.grey[300]! : Colors.transparent),
                                    ),
                                    child: Opacity(
                                      opacity: isEnabled ? 1.0 : 0.3, // Fade out if disabled
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                            Icon(icon, color: isSelected ? Colors.blue[900] : Colors.black54),
                                            const SizedBox(height: 4),
                                            Text(label, style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                                color: isSelected ? Colors.blue[900] : Colors.black87,
                                            )),
                                        ],
                                      ),
                                    ),
                                ),
                            );
                        }).toList();
                    }(), // Invoke the closure
                  ),
                ),
                SizedBox(
                    width: 70, // Slightly smaller
                    height: 70,
                    child: FloatingActionButton(
                        onPressed: state.ghostPosition != null ? () => controller.placeElement(materials) : null,
                        backgroundColor: state.ghostPosition != null ? Colors.blue : Colors.grey,
                        child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                                Icon(Icons.check, size: 24),
                                Text('決定', style: TextStyle(fontSize: 10))
                            ]
                        )
                    )
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentButton({required String label, required bool isSelected, required VoidCallback? onTap, bool isEnabled = true}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Opacity(
        opacity: isEnabled ? 1.0 : 0.3,
        child: ChoiceChip(
          label: Text(label),
          selected: isSelected,
          onSelected: isEnabled && onTap != null ? (_) => onTap() : null,
          selectedColor: Colors.blue, // Clearly visible
          disabledColor: Colors.grey[200],
          labelStyle: TextStyle(
              color: isSelected ? Colors.white : (isEnabled ? Colors.black : Colors.grey),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal
          ),
          showCheckmark: false, 
        ),
      ),
    );
  }

  String _deriveTypeFromName(String name) {
    // Specific Shape Checks FIRST
    if (name.contains('エルボ') || name.contains('Elbow')) return 'elbow';
    if (name.contains('チーズ') || name.contains('Tee')) return 'tee';
    if (name.contains('キャップ') || name.contains('Cap')) return 'cap';
    if (name.contains('ソケット') || name.contains('Socket')) return 'socket';
    if (name.contains('バルブ') || name.contains('Valve') || name.contains('逆止')) return 'valve';
    
    // Eras Check (Case Insensitive)
    final lowerName = name.toLowerCase();
    if (name.contains('エラス') || lowerName.contains('eras')) {
        if (name.contains('メーター') || lowerName.contains('meter')) return 'eras_meter';
        if (name.contains('メス') || lowerName.contains('female')) return 'eras_female';
        return 'eras_male';
    }
    
    // Pipe Checks LAST
    if (name.contains('パイプ') || name.contains('直管') || name.contains('Pipe')) return 'pipe';
    if (name.startsWith('HIVP') || name.startsWith('VP')) return 'pipe'; 

    return 'unknown';
  }
}

class _InteractiveCanvas extends StatefulWidget {
  final DrawingState state;
  final double virtualSize;
  final Offset centerOffset;
  final DrawingController heroController;
  final List<MaterialMaster> materials; // Added

  const _InteractiveCanvas({
      required this.state,
      required this.virtualSize,
      required this.centerOffset,
      required this.heroController,
      required this.materials,
  });

  @override
  State<_InteractiveCanvas> createState() => _InteractiveCanvasState();
}

class _InteractiveCanvasState extends State<_InteractiveCanvas> {
    final TransformationController _transformationController = TransformationController();
    bool _initialized = false;

    @override
    void didChangeDependencies() {
        super.didChangeDependencies();
        if (!_initialized) {
            // Center the view and move "Up" slightly
            final screenSize = MediaQuery.of(context).size;
            final x = -widget.centerOffset.dx + screenSize.width / 2;
            final y = -widget.centerOffset.dy + screenSize.height / 2 + 300; // +300 means moving content DOWN? No.
            
            final targetY = -widget.centerOffset.dy + screenSize.height * 0.3;
            
            _transformationController.value = Matrix4.identity()
                ..translate(x, targetY);
                
            _initialized = true;
        }
    }

    @override
    void didUpdateWidget(_InteractiveCanvas oldWidget) {
        super.didUpdateWidget(oldWidget);
        
        // Auto-Center on Ghost Position Change
        // Only if ghost position changed and is meaningful (not just slight jitter or null)
        if (widget.state.ghostPosition != oldWidget.state.ghostPosition && widget.state.ghostPosition != null) {
            // EXCEPTION: User requested to NOT center after placing an element.
            // If element count increased, it means we just placed something. Skip centering.
            if (widget.state.elements.length > oldWidget.state.elements.length) {
                return;
            }

            WidgetsBinding.instance.addPostFrameCallback((_) {
                 if (!mounted) return;
                 
                 final ghost = widget.state.ghostPosition!;
            
                 // Calculate target translation to center this ghost
                 // Use WIDGET size, not Screen size, to account for headers/footers
                 final Size canvasSize = context.size ?? MediaQuery.of(context).size;
                 final scX = canvasSize.width / 2;
                 final scY = canvasSize.height / 2;
                 
                 // Current Scale (Keep existing scale)
                 final currentScale = _transformationController.value.getMaxScaleOnAxis(); // Approximate
                 
                 final targetTx = scX - (ghost.dx + widget.centerOffset.dx) * currentScale;
                 final targetTy = scY - (ghost.dy + widget.centerOffset.dy) * currentScale;
                 
                 // Preserving exact scale matrix structure:
                 final newMatrix = Matrix4.identity()
                     ..translate(targetTx, targetTy)
                     ..scale(currentScale);
                      
                 _transformationController.value = newMatrix;
            });
        }
    }

    @override
    void dispose() {
        _transformationController.dispose();
        super.dispose();
    }

    @override
    Widget build(BuildContext context) {
        return InteractiveViewer(
            transformationController: _transformationController,
            boundaryMargin: const EdgeInsets.all(500),
            minScale: 0.1,
            maxScale: 3.0,
            constrained: false, // Infinite canvas
            child: SizedBox(
                width: widget.virtualSize,
                height: widget.virtualSize,
                child: GestureDetector(
                    behavior: HitTestBehavior.opaque, // Ensure touches are captured even on empty space
                    onTapUp: (details) {
                        // Transform Tap Local -> World Space
                        final worldTap = details.localPosition - widget.centerOffset;
                        widget.heroController.handleTap(worldTap, widget.materials);
                    },
                    child: CustomPaint(
                        painter: DrawingPainter(
                        elements: widget.state.elements,
                        ghostPosition: widget.state.ghostPosition, 
                        ghostPart: widget.state.selectedPart,
                        ghostRotation: widget.state.currentRotation,
                        ghostLength: widget.state.selectedLength,
                        ghostBend: widget.state.currentBend, // Pass bend state
                        centerOffset: widget.centerOffset, 
                    ),
                ),
                ),
            ),
        );
    }
}

class DrawingPainter extends CustomPainter {
  final List<DrawingElement> elements;
  final Offset? ghostPosition;
  final MaterialMaster? ghostPart;
  final double ghostRotation;
  final double ghostLength;
  final double ghostBend; // New field
  final Offset centerOffset; // New

  DrawingPainter({
    required this.elements,
    this.ghostPosition,
    this.ghostPart,
    this.ghostRotation = 0,
    this.ghostLength = 1000.0,
    this.ghostBend = -90.0, // Default
    this.centerOffset = Offset.zero,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    // Translate origin to centerOffset
    canvas.translate(centerOffset.dx, centerOffset.dy);

    _drawGrid(canvas, size); // Draw grid relative to center

    // Draw existing elements (Relative to 0,0)
    for (final element in elements) {
      _drawElement(
          canvas, 
          element, 
          Offset(element.x, element.y), 
          element.rotation, 
          Colors.black,
          false
      );
    }

    // Draw ghost
  if (ghostPosition != null && ghostPart != null) {
      // Determine Type for Ghost
      String gType = 'ghost';
      final gName = ghostPart!.name;
      
      if (gName.contains('バルブ') || gName.contains('Valve') || gName.contains('逆止')) {
         gType = 'valve';
      } else if (gName.contains('エラス') || gName.contains('Eras')) {
          if (gName.contains('メーター') || gName.contains('meter')) gType = 'eras_meter';
          else if (gName.contains('メス') || gName.contains('female')) gType = 'eras_female';
          else gType = 'eras_male';
      } else if (gName.contains('エルボ') || gName.contains('Elbow')) {
         gType = 'elbow';
      } else if (gName.contains('チーズ') || gName.contains('Tee')) {
         gType = 'tee';
      } else if (gName.contains('キャップ') || gName.contains('Cap')) {
         gType = 'cap';
      } else if (gName.contains('ソケット') || gName.contains('Socket')) {
         gType = 'socket';
      } else if (gName.contains('パイプ') || gName.contains('Pipe') || gName.startsWith('HIVP') || gName.startsWith('VP')) {
         gType = 'pipe';
      }
      
      final tempElement = DrawingElement(
          id: 'ghost', 
          type: gType, 
          x: 0, 
          y: 0, 
          rotation: ghostRotation,
          properties: {
              'shape_data': ghostPart!.shapeData,
              'name': ghostPart!.name,
              'length': ghostLength,
              'bend': ghostBend, // Pass to element
          } 
      );
    
    // Use logical position directly as we are already translated by centerOffset
    final localGhostPos = ghostPosition!;

    _drawElement(
        canvas, 
        tempElement, 
        localGhostPos, 
        ghostRotation, 
        Colors.blue.withOpacity(0.5),
        true,
    );
  }
    
    // Draw Origin Marker
    _drawOrigin(canvas);
    
    canvas.restore();
  }

  void _drawOrigin(Canvas canvas) {
     final p = Paint()..color = Colors.red..strokeWidth = 2;
     canvas.drawLine(const Offset(-10, 0), const Offset(10, 0), p);
     canvas.drawLine(const Offset(0, -10), const Offset(0, 10), p);
  }

  void _drawElement(Canvas canvas, DrawingElement element, Offset pos, double rotation, Color color, bool isGhost, {double? overrideLength}) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(rotation * 3.14159 / 180); // Deg to Rad

    // Priority 1: Use shape_data if available
    final shapeData = element.properties['shape_data'] as Map<String, dynamic>?;
    
    // Priority 2: Fallback based on Type or Name 
    String type = element.type;
    String name = (element.properties['name'] ?? '').toString();
    
    if (type == 'ghost' || type == 'unknown') {
         // Re-derive for ghost using same logic as Controller
         final lowerName = name.toLowerCase();
         
         // 1. Eras Check (Priority)
         if (name.contains('エラス') || lowerName.contains('eras')) {
             if (name.contains('メーター') || lowerName.contains('meter')) type = 'eras_meter';
             else if (name.contains('メス') || lowerName.contains('female')) type = 'eras_female';
             else type = 'eras_male';
         }
         // 2. Specific Shapes 
         else if (name.contains('量水器') || name.contains('Meter')) type = 'meter';
         else if (name.contains('ソケット') || name.contains('Socket')) type = 'socket';
         else if (name.contains('エルボ') || name.contains('Elbow')) type = 'elbow';
         else if (name.contains('チーズ') || name.contains('Tee')) type = 'tee';
         else if (name.contains('キャップ') || name.contains('Cap')) type = 'cap';
         
         // 3. Pipes Last
         else if (name.contains('直管') || name.contains('パイプ') || name.contains('Pipe') || name.startsWith('HIVP') || name.startsWith('VP')) type = 'pipe';
    }

    switch (type) {
      case 'pipe':
        double lenMm = (element.properties['length'] as num?)?.toDouble() ?? 1000.0;
        double halfLenPx = (lenMm / 10.0) / 2.0;

        const double halfWidth = 5.0;
        canvas.drawLine(Offset(-halfLenPx, -halfWidth), Offset(halfLenPx, -halfWidth), paint);
        canvas.drawLine(Offset(-halfLenPx, halfWidth), Offset(halfLenPx, halfWidth), paint);
        
        if (isGhost) _drawSnapPoint(canvas, halfLenPx);
        // Draw End Points for debugging?
        // canvas.drawCircle(Offset(halfLenPx, 0), 2, Paint()..color=Colors.red);
        break;
      case 'elbow':
        double bend = -90.0;
        if (element.properties['bend'] != null) {
            bend = (element.properties['bend'] as num).toDouble();
        }
        
        // Debug
        // print('Paint Elbow ${element.id.substring(0,4)}: Bend=$bend');

        // Normalize bend to 0-360 for safety check
        double bNorm = bend % 360;
        if (bNorm < 0) bNorm += 360;
        
        final rad = bend * math.pi / 180.0; // Use original for sin/cos to preserve direction sign
        final radius = 25.0; 
        
        // P1 Tip
        final p1 = Offset(radius * math.cos(rad), radius * math.sin(rad));
        final norm = Offset(-math.sin(rad), math.cos(rad));
        final p1U = p1 + norm * (-8.0);
        final p1L = p1 + norm * 8.0;
        
        Offset cU, cL;
        
        // Check for singularity (sin approx 0)
        // sin(0)=0, sin(180)=0, sin(360)=0
        bool isStraight = (math.sin(rad).abs() < 0.1);
        
        if (isStraight) {
            cU = Offset(-25, -8); 
            cL = Offset(-25, 8);
        } else {
            // Upper Corner
            double kU = (-8.0 - p1U.dy) / math.sin(rad);
            double cUx = p1U.dx + kU * math.cos(rad);
            cU = Offset(cUx, -8.0);
            
            // Lower Corner
            double kL = (8.0 - p1L.dy) / math.sin(rad);
            double cLx = p1L.dx + kL * math.cos(rad);
            cL = Offset(cLx, 8.0);
        }
        
        final path = Path();
        path.moveTo(-25, -8);
        
        // Determine draw style based on angle sharpness
        // abs(rad) is angle in radians.
        // 90 deg = 1.57 rad.
        // Sharp turn (creating acute corner) happens when we turn MORE than 90 degrees (e.g. 135).
        // Shallow turn (creating obtuse corner) happens when we turn LESS than 90 degrees (e.g. 45).
        
        // Normalize angle to 0..pi for checking sharpness magnitude
        // actually easier to check sin/cos or degrees.
        double absDeg = bNorm; 
        if (absDeg > 180) absDeg = 360 - absDeg; // 0..180 symmetric
        
        // Define Sharpness
        // 0..10: Straight (Handled)
        // 10..80: Shallow (Obtuse corner) -> Use Lines (User prefers 90-like crispness)
        // 80..100: 90-ish (Right angle) -> Use Lines (User explicitly liked this)
        // 100..170: Sharp (Acute corner) -> Use Bezier to cutoff spike
        
        bool useRounding = (absDeg > 110 && absDeg < 170); // Only for very sharp angles

        if (!isStraight) {
            if (useRounding && cU.dx.abs() < 200 && cU.dy.abs() < 200) {
                 // Calculate points slightly before the sharp corner to "chamfer" or round just the tip
                 // Vector P0->cU
                 final v0 = Offset(cU.dx - (-25), cU.dy - (-8));
                 final len0 = v0.distance;
                 final t0 = (len0 - 8.0) / len0; // Stop 8px before corner (or less depending on scale)
                 final startRound = Offset(-25 + v0.dx * t0, -8 + v0.dy * t0);
                 
                 // Vector P1->cU
                 final v1 = Offset(cU.dx - p1U.dx, cU.dy - p1U.dy);
                 final len1 = v1.distance;
                 final t1 = (len1 - 8.0) / len1; 
                 final endRound = Offset(p1U.dx + v1.dx * t1, p1U.dy + v1.dy * t1);

                 if (len0 > 10 && len1 > 10) {
                     path.lineTo(startRound.dx, startRound.dy);
                     path.quadraticBezierTo(cU.dx, cU.dy, endRound.dx, endRound.dy);
                     path.lineTo(p1U.dx, p1U.dy);
                 } else {
                     // Too short for rounding, just draw sharp
                     path.lineTo(cU.dx, cU.dy);
                     path.lineTo(p1U.dx, p1U.dy);
                 }
            } else {
                 path.lineTo(cU.dx, cU.dy);
                 path.lineTo(p1U.dx, p1U.dy);
            }
        } else {
             path.lineTo(p1U.dx, p1U.dy);
        }
        
        path.lineTo(p1L.dx, p1L.dy);
        
        if (!isStraight) {
             if (useRounding && cL.dx.abs() < 200 && cL.dy.abs() < 200) {
                 // Same rounding logic for lower corner
                 // Vector P1L->cL
                 final v1 = Offset(cL.dx - p1L.dx, cL.dy - p1L.dy);
                 final len1 = v1.distance;
                 final t1 = (len1 - 8.0) / len1;
                 final startRound = Offset(p1L.dx + v1.dx * t1, p1L.dy + v1.dy * t1);
                 
                 // Vector P0L->cL
                 final v0 = Offset(cL.dx - (-25), cL.dy - 8);
                 final len0 = v0.distance;
                 final t0 = (len0 - 8.0) / len0;
                 final endRound = Offset(-25 + v0.dx * t0, 8 + v0.dy * t0);

                 if (len0 > 10 && len1 > 10) {
                     path.lineTo(startRound.dx, startRound.dy);
                     path.quadraticBezierTo(cL.dx, cL.dy, endRound.dx, endRound.dy);
                     path.lineTo(-25, 8);
                 } else {
                     path.lineTo(cL.dx, cL.dy);
                     path.lineTo(-25, 8);
                 }
             } else {
                 path.lineTo(cL.dx, cL.dy);
                 path.lineTo(-25, 8);
             }
        } else {
             path.lineTo(-25, 8);
        }
        
        path.close();
        
        canvas.drawPath(path, paint);
        
        // Entry Stop Line (at -20)
        canvas.drawLine(const Offset(-20, -8), const Offset(-20, 8), paint);
        
        // Exit Stop Line (at 20 distance from center)
        final stopDist = 20.0;
        final p1Stop = Offset(stopDist * math.cos(rad), stopDist * math.sin(rad));
        final sU = p1Stop + norm * (-8.0);
        final sL = p1Stop + norm * 8.0;
        canvas.drawLine(sU, sL, paint);
        
        break;
      case 'tee':
      case 'tee':
        // Calculate Branch Angle
        double bend = -90.0;
        if (element.properties['bend'] != null) {
            bend = (element.properties['bend'] as num).toDouble();
        }
        
        // 1. Create Main Body Path (Horizontal)
        final mainPath = Path();
        mainPath.addRect(Rect.fromCenter(center: Offset.zero, width: 40, height: 16));
        
        // 2. Create Branch Body Path
        final branchPath = Path();
        // Start from center (0) to proper length
        // To ensure good overlap with hub, start slightly inside (e.g., 0)
        // Length needs to reach 20? 
        // Tip is at 15 (port location). Let's draw rect from 0 to 20 to cover the port area comfortably.
        branchPath.addRect(const Rect.fromLTWH(0, -8, 20, 16)); 
        
        // Rotate Branch Path
        final matrix = Matrix4.identity()..rotateZ(bend * math.pi / 180.0);
        final rotatedBranchPath = branchPath.transform(matrix.storage);
        
        // 3. Union All Paths
        // Union Main + Branch directly
        final unifiedPath = Path.combine(
            PathOperation.union, 
            mainPath, 
            rotatedBranchPath
        );
        
        canvas.drawPath(unifiedPath, paint);
        
        // Draw Stop Lines for Socket look
        // Main Stop Lines
        canvas.drawLine(const Offset(-15, -8), const Offset(-15, 8), paint);
        canvas.drawLine(const Offset(15, -8), const Offset(15, 8), paint);
        
        // Branch Stop Line
        canvas.save();
        canvas.rotate(bend * math.pi / 180.0);
        canvas.drawLine(const Offset(15, -8), const Offset(15, 8), paint);
        canvas.restore();
        break;
      case 'cap':
        canvas.drawCircle(Offset.zero, 8, paint);
        break;
      case 'socket':
        final rect = Rect.fromCenter(center: Offset.zero, width: 40, height: 16);
        canvas.drawRect(rect, paint);
        canvas.drawLine(Offset(-15, -8), Offset(-15, 8), paint);
        canvas.drawLine(Offset(15, -8), Offset(15, 8), paint);
        break;
      case 'eras_male': 
        // Eras Male (Taper)
        // Structure: Pipe (Left) - Hex/Nut (Middle) - Taper Thread (Right)
        
        // 1. Pipe Section (Left)
        // Range: -20 to -6. Height: 12.
        canvas.drawRect(Rect.fromLTWH(-20, -6, 14, 12), paint);
        
        // 2. Middle Block (Hex Nut)
        // Range: -6 to 4 (Wider). Height: 18 (Taller than pipe).
        canvas.drawRect(Rect.fromLTWH(-6, -9, 10, 18), paint);
        
        // 3. Taper Thread Section (Right)
        // Range: 4 to 18.
        final double threadStart = 4;
        final double threadEnd = 18;
        
        final pathM = Path();
        pathM.moveTo(threadStart, -7); // Base height 14
        pathM.lineTo(threadEnd, -6);   // Tip height 12
        pathM.lineTo(threadEnd, 6);
        pathM.lineTo(threadStart, 7);
        pathM.close();
        
        canvas.drawPath(pathM, paint);
        
        // Diagonal Threads
        final threadPaint = Paint()..color = Colors.black..style = PaintingStyle.stroke..strokeWidth = 0.5;
        for(double x = threadStart + 2; x < threadEnd; x += 3) {
             canvas.drawLine(Offset(x, -6), Offset(x+2, 6), threadPaint);
        }
        break;

      case 'eras_female': 
        // Eras Female (Parallel)
        // Rect Definitions (Stroke)
        final pipeR = Rect.fromLTWH(-20, -6, 14, 12);
        final nutR = Rect.fromLTWH(-6, -9, 10, 18);
        final threadStartF = 4.0;
        final threadEndF = 16.0;
        final heightF = 14.0;
        final threadR = Rect.fromLTWH(threadStartF, -heightF/2, threadEndF - threadStartF, heightF);
        
        if (!isGhost) {
            // Fill White (Only for real elements)
            final threadRFill = Rect.fromLTWH(threadStartF - 0.5, -heightF/2 - 0.5, (threadEndF - threadStartF) + 1.0, heightF + 1.0);
            paint.color = Colors.white;
            paint.style = PaintingStyle.fill;
            canvas.drawRect(pipeR, paint);
            canvas.drawRect(nutR, paint);
            canvas.drawRect(threadRFill, paint); 
        }
        
        // Stroke
        paint.color = color; // Use passed color (Black or GhostBlue)
        paint.style = PaintingStyle.stroke;
        canvas.drawRect(pipeR, paint);
        canvas.drawRect(nutR, paint);
        canvas.drawRect(threadR, paint); 
        break;
      
      case 'eras_meter':
        // Eras Meter
        final mPipeR = Rect.fromLTWH(-20, -6, 14, 12);
        final mNutR = Rect.fromLTWH(-6, -9, 10, 18);
        final mThinR = Rect.fromLTWH(4, -4, 6, 8);
        final mThreadR = Rect.fromLTWH(10, -7, 12, 14);
        
        if (!isGhost) {
            // Fill White
            final mThreadRFill = Rect.fromLTWH(9.5, -7.5, 13.0, 15.0); 
            paint.color = Colors.white;
            paint.style = PaintingStyle.fill;
            canvas.drawRect(mPipeR, paint);
            canvas.drawRect(mNutR, paint);
            canvas.drawRect(mThinR, paint);
            canvas.drawRect(mThreadRFill, paint);
        }
        
        // Stroke
        paint.color = color;
        paint.style = PaintingStyle.stroke;
        canvas.drawRect(mPipeR, paint);
        canvas.drawRect(mNutR, paint);
        canvas.drawRect(mThinR, paint);
        canvas.drawRect(mThreadR, paint);
        break;
      
      case 'meter':
        // Water Meter
        final boxRect = Rect.fromCenter(center: Offset.zero, width: 30, height: 30);
        
        if (!isGhost) {
            paint.color = Colors.white; 
            paint.style = PaintingStyle.fill;
            canvas.drawRect(boxRect, paint);
        }
        
        paint.color = color; // Ghost Blue or Black
        paint.style = PaintingStyle.stroke;
        canvas.drawRect(boxRect, paint);
        
        // Text 'M'
        if (!isGhost) {
            const textSpan = TextSpan(
              text: 'M',
              style: TextStyle(color: Colors.black, fontSize: 20, fontWeight: FontWeight.bold),
            );
            final textPainter = TextPainter(
              text: textSpan,
              textDirection: TextDirection.ltr,
            );
            textPainter.layout(minWidth: 0, maxWidth: 30);
            textPainter.paint(canvas, const Offset(-9, -12)); 
        }
        
        // Check connectivity to hide lines
        bool hideLeft = false;
        bool hideRight = false;
        
        if (!isGhost) {
            // Only hide lines for Real elements
            // ... Logic ...
            Offset rotateVec(Offset v, double deg) {
                 final rad = deg * 3.14159 / 180.0;
                 final c = math.cos(rad);
                 final s = math.sin(rad);
                 return Offset(v.dx * c - v.dy * s, v.dx * s + v.dy * c);
            }
            
            final myPos = Offset(element.x, element.y);
            final tipL = myPos + rotateVec(const Offset(-25, 0), element.rotation);
            final tipR = myPos + rotateVec(const Offset(25, 0), element.rotation);
            
            for (final other in elements) {
                 if (other.id == element.id) continue;
                 final otherPos = Offset(other.x, other.y);
                 if ((otherPos - tipL).distance < 25) hideLeft = true;
                 if ((otherPos - tipR).distance < 25) hideRight = true;
            }
        }

        // Left Thread
        if (hideLeft) {
            // Partial
            canvas.drawLine(const Offset(-25, -7), const Offset(-15, -7), paint);
            canvas.drawLine(const Offset(-25, 7), const Offset(-15, 7), paint);
            canvas.drawLine(const Offset(-15, -7), const Offset(-15, 7), paint);
        } else {
            // Full
            canvas.drawRect(const Rect.fromLTWH(-25, -7, 10, 14), paint);
            
            // Thread lines (only if not ghost? or ghost also has lines?)
            // Usually ghost has lines to show orientation
             final threadP = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 0.5;
             for(double x = -25; x < -15; x += 3) {
                 canvas.drawLine(Offset(x, -7), Offset(x, 7), threadP);
             }
        }
        
        // Right Thread
        if (hideRight) {
            // Partial
            canvas.drawLine(const Offset(15, -7), const Offset(25, -7), paint);
            canvas.drawLine(const Offset(15, 7), const Offset(25, 7), paint);
            canvas.drawLine(const Offset(15, -7), const Offset(15, 7), paint);
        } else {
            // Full
            canvas.drawRect(const Rect.fromLTWH(15, -7, 10, 14), paint);
            
             final threadP = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 0.5;
             for(double x = 15; x < 25; x += 3) {
                 canvas.drawLine(Offset(x, -7), Offset(x, 7), threadP);
             }
        }
        break;
      case 'valve':
        // Check connectivity to hide lines
        bool hideLeft = false;
        
        // Check proximity for BOTH Ghost and Real elements
        Offset rotateVec(Offset v, double deg) {
                final rad = deg * 3.14159 / 180.0;
                final c = math.cos(rad);
                final s = math.sin(rad);
                return Offset(v.dx * c - v.dy * s, v.dx * s + v.dy * c);
        }
        
        // Use 'pos' (rendering position) instead of element.x/y (which might be 0 for ghost)
        final myPos = pos;
        final tipL = myPos + rotateVec(const Offset(-25, 0), rotation); // Use 'rotation' arg
        
        for (final other in elements) {
                if (other.id == element.id) continue;
                final otherPos = Offset(other.x, other.y);
                
                // Check proximity to Left Tip
                if ((otherPos - tipL).distance < 20) {
                    hideLeft = true;
                    break; 
                }
        }
        
        // --- Drawing Definitions ---
        // Left: Male Thread (-25 to -15) - 10mm (Matches Meter)
        // Center: Circle Radius 13 (-13 to 13)
        // Right: Thin Neck (13 to 19), Box (19 to 31)
        // CP is at 21 (Inside Box)
        
        final rLeftThread = const Rect.fromLTWH(-25, -7, 10, 14); // -25 to -15
        final rRightThin = const Rect.fromLTWH(13, -4, 6, 8); // 13 to 19
        final rRightBox = const Rect.fromLTWH(19, -7, 12, 14); // 19 to 31

        // Fill White (Body & Masking)
        if (!isGhost) {
             paint.color = Colors.white;
             paint.style = PaintingStyle.fill;
             
             // Center Circle
             canvas.drawCircle(Offset.zero, 13, paint);

             // Connection Fills (Masking)
             if (!hideLeft) canvas.drawRect(rLeftThread, paint);
             
             // Right Side Fills
             canvas.drawRect(rRightThin, paint); 
             // Box fills to mask inserted threads
             canvas.drawRect(rRightBox, paint);
        }

        paint.color = color;
        paint.style = PaintingStyle.stroke;

        // 1. Left: Parallel Male Thread
        if (hideLeft) {
             canvas.drawLine(const Offset(-15, -7), const Offset(-15, 7), paint);
        } else {
            canvas.drawRect(rLeftThread, paint);
            final threadP = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 0.5;
            for(double x = -25; x < -15; x += 3) {
                 canvas.drawLine(Offset(x, -7), Offset(x, 7), threadP);
            }
        }

        // 2. Center: Circle with X
        canvas.drawCircle(Offset.zero, 13, paint);
        canvas.drawLine(const Offset(-9, -9), const Offset(9, 9), paint);
        canvas.drawLine(const Offset(-9, 9), const Offset(9, -9), paint);

        // 3. Right: Connection Box
        canvas.drawRect(rRightThin, paint); 
        canvas.drawRect(rRightBox, paint); 
        
        break;

      default:
        canvas.drawRect(const Rect.fromLTWH(-10, -10, 20, 20), paint);
    }

    canvas.restore();
  }

  void _drawSnapPoint(Canvas canvas, [double halfLen = 25.0]) {
      final paint = Paint()..color = Colors.green..style = PaintingStyle.fill;
      // Draw at Entry (-halfLen)
      canvas.drawCircle(Offset(-halfLen, 0), 3, paint);
  }
  
  void _drawGrid(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey[300]!
      ..strokeWidth = 1.0;

    const double gridSize = 50.0;
    // Draw grid around (0,0) covering +/- 2500
    for (double x = -2500; x <= 2500; x += gridSize) {
      canvas.drawLine(Offset(x, -2500), Offset(x, 2500), paint);
    }
    for (double y = -2500; y <= 2500; y += gridSize) {
      canvas.drawLine(Offset(-2500, y), Offset(2500, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant DrawingPainter oldDelegate) {
    return true; 
  }
}
