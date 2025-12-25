import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/drawing_controller.dart';
import '../application/drawing_state.dart';
import '../domain/drawing_element.dart';
import '../domain/connection_point.dart'; // Added
import '../../projects/domain/project.dart';

import 'dart:math' as math;

import '../../masters/data/master_repository.dart';
import '../../masters/domain/material_master.dart';
import 'drawing_icons.dart'; // Added

class DrawingScreen extends ConsumerStatefulWidget {
  final Project project;

  const DrawingScreen({super.key, required this.project});

  @override
  ConsumerState<DrawingScreen> createState() => _DrawingScreenState();
}

class _DrawingScreenState extends ConsumerState<DrawingScreen> {
  late TextEditingController _lengthController;
  late ScrollController _sizeScrollController;
  bool _hasInitialScrolled = false;

  int? _expandedGroupId;

  @override
  void initState() {
    super.initState();
    _lengthController = TextEditingController();
    _sizeScrollController = ScrollController();
    
    // Load Drawing on Init
    // Use addPostFrameCallback to ensure provider is ready or just call function?
    // Riverpod provider is accessible via ref in build, but in initState we need manual access or use build.
    // Better to use `ref.read` in `initState`? No, `ref` available in `ConsumerState`.
    // But `initState` runs once.
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
        // Assume project.id is int, convert to string for repo
        ref.read(drawingControllerProvider.notifier)
           .loadDrawing(widget.project.id.toString());
    });
  }

  @override
  void dispose() {
    _lengthController.dispose();
    _sizeScrollController.dispose();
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0, // Maximize space
        title: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true, // Align right (end) of the title area
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
                IconButton(
                icon: const Icon(Icons.undo),
                onPressed: (state.elements.isEmpty && _expandedGroupId == null) ? null : () {
                    if (_expandedGroupId != null) {
                        setState(() { _expandedGroupId = null; });
                    }
                    if (state.elements.isNotEmpty) {
                        controller.undo(materialsAsync.valueOrNull);
                    }
                },
                ),
                const SizedBox(width: 4),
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
                const SizedBox(width: 4),
                // Font Size
                TextButton.icon(
                onPressed: () => _showBulkFontSizeDialog(ref),
                icon: const Icon(Icons.format_size, size: 20),
                label: const Text('サイズ', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(
                    foregroundColor: Colors.black87,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                ),
            ],
          ),
        ),
        actions: const [], // Empty actions
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              color: Colors.white,
              // Use InteractiveViewer for Panning/Zooming
              child: LayoutBuilder(
                  builder: (context, constraints) {
                      return materialsAsync.when(
                          data: (materials) => _InteractiveCanvas(
                              state: state,
                              virtualSize: virtualSize,
                              centerOffset: centerOffset,
                              heroController: controller,
                              materials: materials,
                              viewportSize: Size(constraints.maxWidth, constraints.maxHeight), // Pass Size
                          ),
                          loading: () => const Center(child: CircularProgressIndicator()),
                          error: (_, __) => const SizedBox(),
                      );
                  }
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
    
    // ... [Filters omitted for brevity in replace, but context needed] ...
    // To properly insert at TOP of Column, I need to see the Column start.
    
    // 0. Filter materials: Only show those with Drawing Master data (linked to a Drawing Master)
    final validMaterials = materials.where((m) => m.drawingMasterId != null).toList();

    // 1. Extract Categories from valid materials
    final categories = validMaterials.map((m) => m.category).toSet().toList();
    // Special Categories
    if (!categories.contains('量水器')) {
       categories.add('量水器');
    }

    // Auto-select Water Meter if in that category and nothing selected
    // Use addPostFrameCallback to avoid modifying provider during build
    if (state.selectedCategory == '量水器' && state.selectedPart == null) {
         WidgetsBinding.instance.addPostFrameCallback((_) {
             final size = state.selectedSize ?? '13';
             // Re-generate consistent ID
             final dummy = MaterialMaster(
                 id: ('量水器' + size).hashCode, 
                 name: '量水器 $size',
                 category: '量水器',
                 size: size,
                 drawingMasterId: -1, 
                 connectionRules: {'shape_type': 'meter'}, 
             );
             ref.read(drawingControllerProvider.notifier).selectPart(dummy);
         });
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
        ];
    }

    // Helper to find material for a shape
    MaterialMaster? findMaterialForShape(String type) {
        if (state.selectedCategory == '量水器' && type == 'meter') {
             // Generate Dummy Material
             final size = state.selectedSize ?? '13';
             return MaterialMaster(
                 // Use stable ID based on size hash to ensure UI highlight works
                 id: ('量水器' + size).hashCode, 
                 name: '量水器 $size',
                 category: '量水器',
                 size: size,
                 drawingMasterId: -1, 
                 connectionRules: {'shape_type': 'meter'}, 
             );
        }

        // Filter candidates by:
        // 1. Category Match
        // 2. Compatibility with Active Point (via Controller)
        // 3. SIZE MATCH with Selected Size (Crucial Fix)
        final candidates = validMaterials.where((m) => 
            m.category == state.selectedCategory && 
            controller.isSizeCompatible(m.size) &&
            controller.normalizeSize(m.size) == controller.normalizeSize(state.selectedSize ?? '')
        );
        
        // Simple heuristic matching
        for (final m in candidates) {
            final t = _deriveTypeFromName(m.name);
            if (t == type) return m;
            
            // Special: "Socket" button should find "Reducing Socket" if regular socket not found (or prioritized)
            if (type == 'socket' && t == 'reducing_socket') return m;
        }
        // Fallback for simple names like "HIVP 20" which maps to Pipe
        // Fallback for simple names like "HIVP 20" which maps to Pipe
        if (type == 'pipe') {
           // DANGEROUS: candidates.firstOrNull might return a Socket if no pipe is found!
           // Fix: Only return if the candidate is possibly a pipe (unknown or pipe)
           return candidates.cast<MaterialMaster?>().firstWhere(
               (m) {
                   final t = _deriveTypeFromName(m!.name);
                   return t == 'pipe' || t == 'unknown'; 
               },
               orElse: () => null
           );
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
            if (state.selectedPart != null && _deriveTypeFromName(state.selectedPart!.name) == 'mc_union')
                Container(
                    width: double.infinity,
                    color: Colors.orange[100],
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: const Text(
                        'MCユニオン配置中', 
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.orange, 
                            fontWeight: FontWeight.bold,
                            fontSize: 12
                        )
                    ),
                ),
            // [Moved Here] Existing Mode Toggle (Buttons)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  // Existing (Left, Blue)
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: state.isExistingMode ? Colors.blue : Colors.blue[50],
                        foregroundColor: state.isExistingMode ? Colors.white : Colors.blue,
                         elevation: state.isExistingMode ? 2 : 0,
                      ),
                      onPressed: () {
                          if (!state.isExistingMode) controller.toggleExistingMode();
                      },
                      child: const Text('既設'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // New (Right, Red)
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: !state.isExistingMode ? Colors.red : Colors.red[50],
                        foregroundColor: !state.isExistingMode ? Colors.white : Colors.red,
                        elevation: !state.isExistingMode ? 2 : 0,
                      ),
                      onPressed: () {
                         if (state.isExistingMode) controller.toggleExistingMode();
                      },
                      child: const Text('新設'),
                    ),
                  ),
                ],
              ),
            ),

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
          // Row 2: Size & Branch Button
          Row(
            children: [
                Expanded(
                  child: SingleChildScrollView(
                    controller: _sizeScrollController,
                    scrollDirection: Axis.horizontal,
                    child: Row(
                    children: [
                        // Custom Segmented Toggle for Normal/Reducing
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey[300]!),
                            borderRadius: BorderRadius.circular(20),
                            color: Colors.white,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Normal Side
                              GestureDetector(
                                onTap: () { 
                                    if (state.isReducingMode) {
                                        controller.toggleReducingMode(ref.read(materialsProvider).valueOrNull ?? []); 
                                    }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: !state.isReducingMode ? Colors.blue : Colors.transparent,
                                    borderRadius: const BorderRadius.horizontal(left: Radius.circular(19)),
                                  ),
                                  child: Text('同径', style: TextStyle(
                                    color: !state.isReducingMode ? Colors.white : Colors.black54,
                                    fontWeight: !state.isReducingMode ? FontWeight.bold : FontWeight.normal
                                  )),
                                ),
                              ),
                              // Reducing Side
                              GestureDetector(
                                onTap: () { 
                                    if (!state.isReducingMode) {
                                        controller.toggleReducingMode(ref.read(materialsProvider).valueOrNull ?? []);
                                    }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: state.isReducingMode ? Colors.orange : Colors.transparent,
                                    borderRadius: const BorderRadius.horizontal(right: Radius.circular(19)),
                                  ),
                                  child: Text('異径', style: TextStyle(
                                    color: state.isReducingMode ? Colors.white : Colors.black54,
                                    fontWeight: state.isReducingMode ? FontWeight.bold : FontWeight.normal
                                  )),
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        // Filtered Sizes
                         ...sizes.where((size) {
                             final hasX = size.contains('x');
                             if (state.isReducingMode) return hasX; // Reducing Mode: Show 'AxB'
                             return !hasX; // Normal Mode: Show 'A'
                         }).map<Widget>((size) { 
                            final isAvailable = controller.isSizeCompatible(size);
                            final isSelected = controller.normalizeSize(state.selectedSize) == controller.normalizeSize(size);
                            
                            // Smart Labeling: Flip display if context implies reverse flow
                            String displayText = size;
                            if (size.contains('x')) {
                                final parts = size.split('x');
                                final current = controller.normalizeSize(state.selectedSize);
                                // If connecting FROM 13 (second part) -> Show 13x20
                                if (parts.length == 2 && parts[1] == current) {
                                    displayText = '${parts[1]}x${parts[0]}';
                                }
                            }

                            return _buildSegmentButton(
                            label: displayText,
                            isSelected: isSelected,
                            isEnabled: isAvailable, 
                            onTap: isAvailable ? () => controller.selectSize(size) : null,
                            );
                    }).toList(),
                    ],
                    ),
                  ),
                ),

                   // [User Request] Pinned to Right
                   if (state.unresolvedBranches.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Padding(
                            padding: const EdgeInsets.only(right: 8, top: 4, bottom: 4),
                            child: ElevatedButton.icon(
                                icon: const Icon(Icons.redo, size: 16, color: Colors.white),
                                label: const Text('分岐へ', style: TextStyle(color: Colors.white, fontSize: 12)),
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.orange,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                ),
                                onPressed: () {
                                    controller.jumpToNextBranch();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('次の分岐へ移動しました'), duration: Duration(milliseconds: 800)),
                                    );
                                },
                            ),
                        )
                   ]
            ],
          ),
          const Divider(height: 1),
          // Row 3: Shape Buttons

          // Row 3: Shape Buttons (2 ROWS)
          GestureDetector(
              onTap: () {
                  if (_expandedGroupId != null) {
                      setState(() {
                          _expandedGroupId = null;
                      });
                  }
              },
              behavior: HitTestBehavior.opaque, 
              child: Container(
                height: 160, // Reduced height for compact layout
                padding: const EdgeInsets.all(8),
                child: 
                    Builder(
                        builder: (context) {
                            final materials = ref.watch(materialsProvider).valueOrNull ?? [];
                            
                            // 1. Build Static List (ROW 1) - ALWAYS
                            final staticList = currentShapes
                                .where((shape) {
                                    if (state.isReducingMode && shape['type'] == 'pipe') return false;
                                    return true;
                                })
                                .expand((shape) {
                                   final type = shape['type'] as String;
                                   final material = findMaterialForShape(type);
                                   // Skip items that belong to a group (they go to Row 2)
                                   if (material != null && material.menuGroupId != null) return <Map<String, dynamic>>[];

                                   bool isCompatible = false;
                                   if (material != null) isCompatible = controller.checkCompatibilityForPart(material); 
                                   
                                   return [{
                                       ...shape,
                                       'isCompatible': isCompatible,
                                       'hasMaterial': material != null,
                                       'material': material,
                                       'isGroup': false,
                                       'rowIndex': 1,
                                   }];
                                })
                                .toList();
                            
                            // 1.5 Add "Leftover" Standalone items to Row 1
                            final row1Items = [...staticList];

                            // -- Calculate Covered IDs --
                            final coveredIds = <int>{};
                            for (var s in staticList) {
                                if (s['material'] != null) coveredIds.add((s['material'] as MaterialMaster).id);
                            }
                            // Also exclude items that are in groups (they go to Row 2)
                            final allInScope = materials.where((m) => 
                                 m.category == state.selectedCategory && 
                                 controller.normalizeSize(m.size) == controller.normalizeSize(state.selectedSize ?? '')
                             ).toList();
                            
                            for (var m in allInScope) {
                                if (m.menuGroupId != null) coveredIds.add(m.id);
                            }

                            // -- Find Leftovers --
                            final leftovers = allInScope.where((m) => !coveredIds.contains(m.id) && _deriveTypeFromName(m.name) != 'mc_union').toList();
                            
                            // -- Add Buttons --
                            for (final m in leftovers) {
                                 // Determine Type
                                 String displayType = 'other'; 
                                 final t = _deriveTypeFromName(m.name);
                                 if (t != 'unknown') displayType = t;
                                 
                                 // Label
                                 String label = m.displayName ?? m.name;
                                 label = label.replaceAll(state.selectedCategory, '').trim(); 
                                 if (label.isEmpty) label = m.name; 

                                 bool isCompatible = controller.checkCompatibilityForPart(m);

                                 row1Items.add({
                                     'type': displayType,
                                     'label': label,
                                     'material': m,
                                     'isCompatible': isCompatible,
                                     'hasMaterial': true,
                                     'isGroup': false,
                                     'rowIndex': 1, 
                                 });
                            }

                            // [RESTORED] Sort Row 1: Compatible items first!
                            row1Items.sort((a, b) {
                                final bool aCompat = a['isCompatible'] == true;
                                final bool bCompat = b['isCompatible'] == true;
                                if (aCompat != bCompat) return aCompat ? -1 : 1;
                                // Maintain original order otherwise (handled by list stability or implicit index)
                                // We can't easily rely on 'index' here as it's mixed, but default stable sort helps.
                                return 0;
                            });

                            // 2. Build Row 2 Content
                            // We calculate BOTH 'Collapsed' (Groups) and 'Expanded' (Details) states
                            // so we can switch between them in the UI logic, but efficiently.
                            
                            // 2a. Collapsed Content (Groups)
                            final List<Map<String, dynamic>> row2Collapsed = [];
                            
                            // Candidates for Row 2
                              final candidates = materials.where((m) => 
                                  m.menuGroupId != null &&
                                  m.category == state.selectedCategory && 
                                  controller.normalizeSize(m.size) == controller.normalizeSize(state.selectedSize ?? '')
                              ).toList();
                              
                              final uniqueGroupIds = candidates.map((m) => m.menuGroupId!).toSet();
                              
                              for (final gid in uniqueGroupIds) {
                                  final groupMaterials = candidates.where((m) => m.menuGroupId == gid).toList();
                                  if (groupMaterials.isEmpty) continue;
                                  final rep = groupMaterials.first;
                                  
                                  // Determine visual state
                                  bool isGroupActive = _expandedGroupId == gid; // Is currently expanding?
                                  bool isGroupSelected = state.selectedPart != null && groupMaterials.any((m) => m.id == state.selectedPart!.id);
                                  
                                  String label = rep.menuGroupName ?? 'Group';
                                  String displayType = rep.menuGroupIcon ?? 'eras_all';
                                  if (displayType == 'eras_main') displayType = 'eras_all';

                                  if (isGroupSelected) {
                                      // If selected, show variant details in label
                                      final selected = materials.firstWhere((m) => m.id == state.selectedPart!.id);
                                      String variantName = selected.displayName ?? selected.name;
                                      if (selected.name.contains('オス')) variantName = 'オス';
                                      else if (selected.name.contains('メス')) variantName = 'メス';
                                      else if (selected.name.contains('メーター')) variantName = 'メーター';
                                      
                                      label = '${rep.menuGroupName}\n$variantName';
                                      
                                      // Update Icon for selected state
                                      if (selected.name.contains('オス')) displayType = 'eras_male';
                                      else if (selected.name.contains('メス')) displayType = 'eras_female';
                                      else if (selected.name.contains('メーター')) displayType = 'eras_meter';
                                      else {
                                          final t = _deriveTypeFromName(selected.name);
                                          if (t != 'unknown') displayType = t;
                                      }
                                  }

                                  row2Collapsed.add({
                                      'type': displayType,
                                      'label': label,
                                      'material': isGroupSelected ? materials.firstWhere((m) => m.id == state.selectedPart!.id) : rep,
                                      'isCompatible': groupMaterials.any((m) => controller.checkCompatibilityForPart(m)),
                                      'hasMaterial': true, 
                                      'isGroup': true,
                                      'groupId': gid,
                                      'sortOrder': rep.groupSortOrder,
                                      'isSelected': isGroupSelected || isGroupActive, // Highlight if selected OR expanded
                                  });
                              }
                              // Sort Row 2 Collapsed
                              row2Collapsed.sort((a,b) => (a['sortOrder'] as int? ?? 0).compareTo(b['sortOrder'] as int? ?? 0));


                            // 2b. Expanded Content (Details for _expandedGroupId)
                            final List<Map<String, dynamic>> row2Expanded = [];
                            if (_expandedGroupId != null) {
                                 final groupItems = candidates.where((m) => m.menuGroupId == _expandedGroupId).toList();
                                 // Sort items
                                 groupItems.sort((a, b) {
                                      if (a.groupSortOrder != b.groupSortOrder) return a.groupSortOrder.compareTo(b.groupSortOrder);
                                      int scoreA = a.name.contains('オス') ? 1 : a.name.contains('メス') ? 2 : 3;
                                      int scoreB = b.name.contains('オス') ? 1 : b.name.contains('メス') ? 2 : 3;
                                      if (scoreA != scoreB) return scoreA.compareTo(scoreB);
                                      return a.name.compareTo(b.name);
                                 });

                                 for (final m in groupItems) {
                                      String displayType = 'eras_meter'; 
                                      if (m.name.contains('オス')) displayType = 'eras_male';
                                      else if (m.name.contains('メス')) displayType = 'eras_female';
                                      else if (m.name.contains('メーター') || m.name.toLowerCase().contains('meter')) displayType = 'eras_meter';
                                      else {
                                          final t = _deriveTypeFromName(m.name);
                                          displayType = (t != 'unknown') ? t : 'eras_meter';
                                      }
                                      
                                      String label = m.displayName ?? m.name;
                                      if (m.name.contains('オス')) label = 'オス';
                                      else if (m.name.contains('メス')) label = 'メス';
                                      else if (m.name.contains('メーター')) label = 'メーター';

                                      row2Expanded.add({
                                          'type': displayType,
                                          'label': label,
                                          'material': m,
                                          'isCompatible': controller.checkCompatibilityForPart(m),
                                          'hasMaterial': true,
                                          'isGroup': false, 
                                          'isExpandedItem': true,
                                          'rowIndex': 2, 
                                      });
                                 }
                            }

                            // Build Helper
                            Widget buildRow(List<Map<String, dynamic>> items, {Key? key}) {
                                return ListView(
                                    key: key,
                                    scrollDirection: Axis.horizontal,
                                    children: items.map((shape) {
                                         final label = shape['label'] as String;
                                         final isCompatible = shape['isCompatible'] as bool;
                                         final material = shape['material'] as MaterialMaster?;
                                         final hasMaterial = shape['hasMaterial'] as bool;
                                         final isEnabled = hasMaterial && isCompatible; 
                                         
                                         // Highlight Logic
                                         bool isSelected = false;
                                         if (shape['isGroup'] == true) {
                                             // Highlight if Group matches Expanding OR Selected Part belongs to Group
                                             if (_expandedGroupId != null && shape['groupId'] == _expandedGroupId) isSelected = true;
                                             else if (state.selectedPart != null && shape['groupId'] != null) {
                                                isSelected = materials.any((m) => m.id == state.selectedPart!.id && m.menuGroupId == shape['groupId']);
                                             }
                                         } else {
                                             isSelected = state.selectedPart != null && state.selectedPart?.id == material?.id;
                                         }

                                         return GestureDetector(
                                            onTap: isEnabled ? () {
                                                if (shape['isGroup'] == true) {
                                                    final gid = shape['groupId'] as int?;
                                                    if (gid != null) {
                                                        setState(() { _expandedGroupId = gid; });
                                                    }
                                                } else if (shape['isExpandedItem'] == true) {
                                                    if (material != null) controller.selectPart(material);
                                                    // Keep menu open or close? User asked to see it "opening", likely keep open to select others? 
                                                    // "Open button -> 2nd row expands". Selecting usually closes or select.
                                                    // Let's keep open for now or add explicit close?
                                                    // Actually, if we tap a variant, we select it.
                                                    // setState(() { _expandedGroupId = null; }); // Optional: auto-close
                                                } else {
                                                    if (material != null) controller.selectPart(material);
                                                }
                                            } : null,
                                            child: Container(
                                                width: 60,
                                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                                decoration: BoxDecoration(
                                                    color: isSelected ? Colors.blue[100] : (isEnabled ? Colors.transparent : Colors.grey[200]),
                                                    borderRadius: BorderRadius.circular(8),
                                                    border: isSelected ? Border.all(color: Colors.blue, width: 2) : Border.all(color: isEnabled ? Colors.grey[300]! : Colors.transparent),
                                                ),
                                                child: Opacity(
                                                  opacity: isEnabled ? 1.0 : 0.3,
                                                  child: Column(
                                                    mainAxisAlignment: MainAxisAlignment.start,
                                                    children: [
                                                        const SizedBox(height: 12),
                                                        ShapeIcon(
                                                          type: shape['type'] as String,
                                                          size: 28, 
                                                          // Active Group Icon Color
                                                          color: isSelected ? Colors.blue[900]! : Colors.black54,
                                                        ),
                                                        const SizedBox(height: 4),
                                                        Text(
                                                            label, 
                                                            textAlign: TextAlign.center,
                                                            maxLines: 2,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: TextStyle(
                                                                fontSize: 10,
                                                                height: 1.2,
                                                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                                                color: isSelected ? Colors.blue[900] : Colors.black87,
                                                            )
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                            ),
                                         );
                                    }).toList(),
                                );
                            }

                            return Column(
                                children: [
                                    // Row 1 (Static) - Always Visible
                                    Expanded(child: buildRow(row1Items)),
                                    
                                    const SizedBox(height: 4),
                                    
                                    // Row 2 (Animated)
                                    Expanded(
                                        child: Row(
                                            children: [
                                                Expanded(
                                                    child: AnimatedSwitcher(
                                                        duration: const Duration(milliseconds: 300),
                                                        transitionBuilder: (Widget child, Animation<double> animation) {
                                                            // Slide Transition for Drawer Effect
                                                            final offsetAnimation = Tween<Offset>(
                                                                begin: const Offset(0.0, 0.2), // Slight slide up
                                                                end: Offset.zero,
                                                            ).animate(animation);
                                                            return FadeTransition(
                                                                opacity: animation,
                                                                child: SlideTransition(
                                                                    position: offsetAnimation,
                                                                    child: child,
                                                                ),
                                                            );
                                                        },
                                                        child: _expandedGroupId != null 
                                                            // Expanded View
                                                            ? Container(
                                                                key: ValueKey('expanded_$_expandedGroupId'),
                                                                // background highlight for expanded area
                                                                decoration: BoxDecoration(
                                                                    color: Colors.blue.withOpacity(0.05),
                                                                    borderRadius: BorderRadius.circular(8),
                                                                ),
                                                                child: Row(children: [
                                                                    // Back Button (to collapse)
                                                                    GestureDetector(
                                                                        onTap: () => setState(() { _expandedGroupId = null; }),
                                                                        child: Container(
                                                                            width: 30,
                                                                            color: Colors.transparent,
                                                                            child: const Icon(Icons.arrow_back_ios, size: 16, color: Colors.blue),
                                                                        ),
                                                                    ),
                                                                    Expanded(child: buildRow(row2Expanded, key: ValueKey('list_$_expandedGroupId')))
                                                                ]),
                                                              )
                                                            // Default View
                                                            : buildRow(row2Collapsed, key: const ValueKey('collapsed')), 
                                                    ),
                                                ),
                                                
                                                // Place Button
                                                Column(
                                                    mainAxisAlignment: MainAxisAlignment.end,
                                                    children: [
                                                         SizedBox(
                                                            width: 60,
                                                            height: 60, 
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
                                                         )
                                                    ]
                                                ),
                                            ]
                                        )
                                    ),
                                ]
                            );
                        }
                    ),
              ),
            ), // Close GestureDetector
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
    if (name.contains('MCユニオン') || name.contains('mc union')) return 'mc_union';
    if (name.contains('エルボ') || name.contains('Elbow')) return 'elbow';
    if (name.contains('チーズ') || name.contains('Tee')) return 'tee';
    if (name.contains('キャップ') || name.contains('Cap')) return 'cap';
    if (name.contains('ソケット') || name.contains('Socket')) return 'socket';
    if (name.contains('バルブ') || name.contains('Valve') || name.contains('逆止')) return 'valve';
    if (name.contains('シモク') || name.contains('shimoku')) return 'shimoku';
    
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

  void _showBulkFontSizeDialog(WidgetRef ref) {
      double tempSize = 12.0;
      showDialog(
          context: context,
          builder: (ctx) {
              return StatefulBuilder(
                  builder: (context, setDialogState) {
                      return AlertDialog(
                          title: const Text('文字サイズ一括変更'),
                          content: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                  const Text('全ての要素の文字サイズを変更します'),
                                  const SizedBox(height: 16),
                                  Row(
                                      children: [
                                          const Text('サイズ: '),
                                          Text(tempSize.toStringAsFixed(0), style: const TextStyle(fontWeight: FontWeight.bold)),
                                      ],
                                  ),
                                  Slider(
                                      value: tempSize,
                                      min: 8,
                                      max: 40,
                                      divisions: 16,
                                      onChanged: (val) => setDialogState(() => tempSize = val),
                                  ),
                              ],
                          ),
                          actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('キャンセル')),
                              ElevatedButton(
                                  onPressed: () {
                                      ref.read(drawingControllerProvider.notifier).updateAllFontSize(tempSize);
                                      Navigator.pop(ctx);
                                  },
                                  child: const Text('一括適用'),
                              ),
                          ],
                      );
                  }
              );
          }
      );
  }
}

class _InteractiveCanvas extends StatefulWidget {
  final DrawingState state;
  final double virtualSize;
  final Offset centerOffset;
  final DrawingController heroController;
  final List<MaterialMaster> materials; 
  final Size viewportSize; // Added

  const _InteractiveCanvas({
      required this.state,
      required this.virtualSize,
      required this.centerOffset,
      required this.heroController,
      required this.materials,
      required this.viewportSize,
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
            // Center the view based on Viewport constraints
            final vp = widget.viewportSize;
            
            final x = -widget.centerOffset.dx + vp.width / 2;
            // Center exactly: -offset + halfViewport
            final targetY = -widget.centerOffset.dy + vp.height / 2; 
            
            _transformationController.value = Matrix4.identity()
                ..translate(x, targetY);
                
            _initialized = true;
        }
    }

    @override
    void didUpdateWidget(_InteractiveCanvas oldWidget) {
        super.didUpdateWidget(oldWidget);
        
        // Auto-Center on Connection Point Change (Undo/Place)
        // User wants to see the CONNECTION JOINT, not necessarily the Ghost center.
        
        // Auto-Center Logic Refinement
        // - Trigger on Placement/Undo (lengthChanged)
        // - Trigger on New Part Selection (partChanged)
        // - DO NOT Trigger on Ghost Move (ghostChanged) to allow free panning
        
        final bool lengthChanged = widget.state.elements.length != oldWidget.state.elements.length;
        final bool partChanged = widget.state.selectedPart != oldWidget.state.selectedPart;
        
        // Check if we have a valid target (Active Connection Point preferred, or Ghost)
        final targetPoint = widget.state.activeConnectionPoint?.position ?? widget.state.ghostPosition;
        
        // Only auto-center if a "Major Event" occurred
        if ((lengthChanged || partChanged) && targetPoint != null) {
            
            // Add slight delay to ensure layout passes and InteractiveViewer is ready
            WidgetsBinding.instance.addPostFrameCallback((_) async {
                 if (!mounted) return;
                 await Future.delayed(const Duration(milliseconds: 50));
                 if (!mounted) return;
                 
                  final RenderBox? box = context.findRenderObject() as RenderBox?;
                  if (box == null || !box.hasSize) return;
                  
                  // Re-fetch target
                  final currentTarget = widget.state.activeConnectionPoint?.position ?? widget.state.ghostPosition;
                  if (currentTarget == null) return;
                  
                  // [FIX] Use Local Box Center (Viewport Center) instead of Global Screen Center
                  // This ensures we center on the visible Canvas Area, not the Device Screen.
                  final scX = box.size.width / 2;
                  final scY = box.size.height / 2; 
                 
                 // Current Scale (Keep existing scale)
                 final currentScale = _transformationController.value.getMaxScaleOnAxis(); 
                 
                 final targetTx = scX - (currentTarget.dx + widget.centerOffset.dx) * currentScale;
                 final targetTy = scY - (currentTarget.dy + widget.centerOffset.dy) * currentScale;
                 
                 final newMatrix = Matrix4.identity()
                     ..translate(targetTx, targetTy)
                     ..scale(currentScale);
                      
                 _transformationController.value = newMatrix;
            });
        }
    }

    void _showEditLabelDialog(BuildContext context, DrawingElement element, String currentText) {
        final ctrl = TextEditingController(text: currentText);
        showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
                title: const Text('ラベル編集'),
                content: TextField(
                    controller: ctrl,
                    decoration: const InputDecoration(labelText: '名称・サイズ'),
                    autofocus: true,
                ),
                actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('キャンセル'),
                    ),
                    TextButton(
                        onPressed: () {
                            widget.heroController.updateLabelText(element.id, ctrl.text);
                            Navigator.pop(ctx);
                        },
                        child: const Text('保存'),
                    ),
                ],
            )
        );
    }

    @override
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
                        widget.heroController.updateGhostPosition(worldTap, allMaterials: widget.materials);
                        widget.heroController.handleTap(worldTap, widget.materials);
                    },
                    child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                             // 1. Drawings (Pipes + Leader Lines)
                             CustomPaint(
                                painter: DrawingPainter(
                                elements: widget.state.elements,
                                ghostPosition: widget.state.ghostPosition, 
                                ghostPart: widget.state.selectedPart,
                                ghostRotation: widget.state.currentRotation,
                                ghostLength: widget.state.selectedLength,
                                ghostBend: widget.state.currentBend, // Pass bend state
                                centerOffset: widget.centerOffset, 
                                activePoint: widget.state.activeConnectionPoint, 
                                isExistingMode: widget.state.isExistingMode,
                                allMaterials: widget.materials, // PASS MATERIALS
                            ),
                            child: Container(), // Fill space 
                            ),
                            
                             // 2. Interactive Labels
                             ...widget.state.elements.where((e) => e.labelX != null && e.labelY != null && !e.isExisting).map((e) {
                                 final labelPos = Offset(e.labelX!, e.labelY!) + widget.centerOffset + Offset(e.x, e.y);
                                 
                                 // Default Name logic checks
                                 String text = e.labelText ?? '';
                                 if (text.isEmpty) {
                                     // 1. Try Lookup by ID
                                     if (e.materialMasterId != null) {
                                         final mat = widget.materials.firstWhere((m) => m.id == e.materialMasterId, orElse: () => MaterialMaster(id: -1, name: '', category: '', size: '', shapeData: {}));
                                         if (mat.id != -1) {
                                             text = '${mat.name} ${mat.size}';
                                         }
                                     }
                                     // 2. Fallback to properties
                                     if (text.isEmpty) {
                                         final rawName = e.properties['name'] ?? '';
                                         final size = e.properties['size'] ?? '';
                                         text = '$rawName $size';
                                     }
                                 }

                                 final fontSize = (e.properties['fontSize'] as num? ?? 15).toDouble();
                                 final verticalOffset = fontSize + 8.0;

                                 return Positioned(
                                     left: labelPos.dx,
                                     top: e.type == 'pipe' ? labelPos.dy : labelPos.dy - verticalOffset, 
                                     child: FractionalTranslation(
                                         translation: e.type == 'pipe' ? const Offset(-0.5, -0.5) : Offset.zero,
                                         child: GestureDetector(
                                         onPanUpdate: (d) {
                                             // Calculate New World Pos
                                              final scale = _transformationController.value.getMaxScaleOnAxis();
                                              final delta = d.delta / scale;
                                              
                                              final currentWorld = Offset(e.x, e.y) + Offset(e.labelX!, e.labelY!);
                                              final newWorld = currentWorld + delta;
                                              
                                              widget.heroController.updateLabelPosition(e.id, newWorld);
                                         },
                                         onTap: () {
                                             _showEditLabelDialog(context, e, text);
                                         },
                                         child: Container(
                                             padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                             child: Text(
                                                 text,
                                                 style: TextStyle(
                                                   fontSize: fontSize,
                                                   color: Colors.black,
                                                   fontWeight: FontWeight.bold
                                                 ),
                                             ),
                                         ),
                                     ),
                                  ),                                 );
                             }).toList(),
                        ],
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
  final double ghostBend;
  final Offset centerOffset;
  final ConnectionPoint? activePoint;
  final bool isExistingMode;
  final List<MaterialMaster> allMaterials; // ADDED

  DrawingPainter({
    required this.elements,
    this.ghostPosition,
    this.ghostPart,
    this.ghostRotation = 0,
    this.ghostLength = 1000.0,
    this.ghostBend = -90.0,
    this.centerOffset = Offset.zero,
    this.activePoint,
    this.isExistingMode = false,
    this.allMaterials = const [], // ADDED
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    // Translate origin to centerOffset
    canvas.translate(centerOffset.dx, centerOffset.dy);

    _drawGrid(canvas, size); // Draw grid relative to center

    // Draw elements with layering: Existing (Blue) first, then New (Red) on top.
    final sortedElements = List<DrawingElement>.from(elements)
      ..sort((a, b) {
        if (a.isExisting && !b.isExisting) return -1;
        if (!a.isExisting && b.isExisting) return 1;
        return 0;
      });

    for (final element in sortedElements) {
      _drawElement(
          canvas, 
          element, 
          Offset(element.x, element.y), 
          element.rotation, 
          element.isExisting ? Colors.blue : Colors.red, // Color based on Status (Blue=Existing, Red=New)
          false
      );
      
      // Draw Auto-Label
      if (element.labelX != null && element.labelY != null && !element.isExisting) {
           _drawLabel(canvas, element);
      }
    }

    // Draw ghost
  if (ghostPosition != null && ghostPart != null) {
      // Determine Type for Ghost
      String gType = 'ghost';
      final gName = ghostPart!.name;
      
      if (gName.contains('止水') || gName.contains('Stop Valve')) {
          gType = 'stop_valve';
      } else if (gName.contains('バルブ') || gName.contains('Valve') || gName.contains('逆止')) {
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
      } else if (gName.contains('MCユニオン')) {
         gType = 'mc_union';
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
        gType == 'mc_union' 
          ? Colors.orange.withOpacity(0.8) 
          : (isExistingMode ? Colors.blue.withOpacity(0.5) : Colors.red.withOpacity(0.5)),
        true,
    );
  }
    
    // Draw Origin Marker
    _drawOrigin(canvas);
    
    // Draw Active Cursor (Where drawing happens next)
    if (activePoint != null && ghostPosition == null) {
         // Only show if Ghost is NOT showing (user hasn't selected a new part yet)
         // OR show always to indicate anchor?
         // User "I don't know where it is being drawn".
         // Even if ghost is shown, it might be helpful to see the anchor.
         _drawActiveCursor(canvas, activePoint!);
    } else if (activePoint != null) {
         // Even if ghost is there, draw a small anchor
        _drawActiveCursor(canvas, activePoint!, small: true);
    }
    
    canvas.restore();
  }

  void _drawActiveCursor(Canvas canvas, ConnectionPoint cp, {bool small = false}) {
      final paint = Paint()
        ..color = Colors.redAccent.withOpacity(0.8)
        ..style = PaintingStyle.fill;
      
      final strokePaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      canvas.save();
      canvas.translate(cp.position.dx, cp.position.dy);
      canvas.rotate(cp.angle * math.pi / 180.0);
      
      if (!small) {
          // Large Arrow Layout
          
          // [User Request] Offset to avoid overlapping the previous element
          // Move "forward" in the direction of the angle
          canvas.translate(30, 0);

          // Pointing RIGHT (0 deg)
          final path = Path();
          path.moveTo(0, 0); // Tip
          path.lineTo(-12, -8); // Backwards and up (Smaller)
          path.lineTo(-12, 8); // Backwards and down
          path.close();
          
          canvas.drawPath(path, paint);
          canvas.drawPath(path, strokePaint);
          
          // Optional: Connecting line from origin?
          // canvas.drawLine(Offset(-30, 0), Offset(0, 0), Paint()..color=Colors.redAccent..strokeWidth=1..style=PaintingStyle.stroke..pathEffect=DashPathEffect...);
      } else {
          // Small Anchor (Just a dot/cross)
           canvas.drawCircle(Offset.zero, 4, paint);
           canvas.drawCircle(Offset.zero, 4, strokePaint);
      }
      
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
     if (name.contains('シモク') || name.contains('Shimoku') || name.contains('simoku')) {
             type = 'shimoku';
         } else if (name.contains('エラス') || lowerName.contains('eras')) {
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
      case 'reducing_socket': // Use unified design as requested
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
      
      case 'shimoku':
        // Shimoku (Eras Female without Nut, Joined)
        // Pipe Part
        final sPipeR = const Rect.fromLTWH(-20, -6, 14, 12);
        // Female Part (Shifted left by 10 from original 4 -> -6)
        final sFemaleR = const Rect.fromLTWH(-6, -7, 12, 14);
        
        if (!isGhost) {
            paint.color = Colors.white;
            paint.style = PaintingStyle.fill;
            canvas.drawRect(sPipeR, paint);
            canvas.drawRect(sFemaleR, paint);
        }
        
        paint.color = color;
        paint.style = PaintingStyle.stroke;
        canvas.drawRect(sPipeR, paint);
        canvas.drawRect(sFemaleR, paint);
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

       case 'mc_union':
         // MC Union (Sleeve) with Revised Geometry: Sides THICKER than center
         // Center Box: Height 14
         final centerR = Rect.fromCenter(center: Offset.zero, width: 22, height: 14);
         // Side Caps: Height 18
         final leftCap = const Rect.fromLTWH(-21, -9, 10, 18);
         final rightCap = const Rect.fromLTWH(11, -9, 10, 18);

         if (!isGhost) {
             paint.color = Colors.white;
             paint.style = PaintingStyle.fill;
             canvas.drawRect(centerR, paint);
             canvas.drawRect(leftCap, paint);
             canvas.drawRect(rightCap, paint);
         }
         
         paint.color = color;
         paint.style = PaintingStyle.stroke;
         canvas.drawRect(centerR, paint);
         canvas.drawRect(leftCap, paint);
         canvas.drawRect(rightCap, paint);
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
            canvas.save();
            
            // Check absolute rotation
            double absRot = rotation % 360;
            if (absRot < 0) absRot += 360;
            
            // If upside down (90 < rot < 270), rotate 180 local
            if (absRot > 90 && absRot < 270) {
                canvas.rotate(math.pi); 
                // Adjust text position for rotated state (relative to 0,0)
                // Originally (-9, -12).
                // After 180 rot, (-9, -12) becomes (9, 12).
                // We want it centered. Text size is ~20x20. 
                // Let's assume centered at 0,0.
                // Draw at (-7, -10) ??
                
                // Let's rely on Centered TextPainter
                final textSpan = TextSpan(
                  text: 'M',
                  style: TextStyle(color: Colors.black, fontSize: 20, fontWeight: FontWeight.bold),
                );
                final textPainter = TextPainter(
                  text: textSpan,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                );
                textPainter.layout(minWidth: 30, maxWidth: 30);
                // Center align in 30 width.
                // Draw offset:
                // Normal: (-15, -12)
                textPainter.paint(canvas, const Offset(-15, -12));
                
            } else {
                final textSpan = TextSpan(
                  text: 'M',
                  style: TextStyle(color: Colors.black, fontSize: 20, fontWeight: FontWeight.bold),
                );
                final textPainter = TextPainter(
                  text: textSpan,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                );
                textPainter.layout(minWidth: 30, maxWidth: 30);
                textPainter.paint(canvas, const Offset(-15, -12)); 
            }
            canvas.restore();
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
                // [FIX] Reduced threshold from 20 to 5 to allow Shimoku (Dist 6) to show thread,
                // while still hiding for Cap (Dist 0).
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
             canvas.drawRect(rLeftThread, paint); // Always fill background rect to prevent gap
             
             // Right Side Fills
             canvas.drawRect(rRightThin, paint); 
             // Box fills to mask inserted threads
             canvas.drawRect(rRightBox, paint);
        }

        paint.color = color;
        paint.style = PaintingStyle.stroke;

        // 1. Left: Parallel Male Thread
        // 1. Left: Parallel Male Thread
        if (hideLeft) {
             // If Connected (Hidden), Draw ']' shape (Top, Right, Bottom). 
             // Skip Left Line to avoid double-thickness with the Female part's connector.
             canvas.drawLine(rLeftThread.topLeft, rLeftThread.topRight, paint); // Top
             canvas.drawLine(rLeftThread.bottomLeft, rLeftThread.bottomRight, paint); // Bottom
             canvas.drawLine(rLeftThread.topRight, rLeftThread.bottomRight, paint); // Right
        } else {
            canvas.drawRect(rLeftThread, paint); // Full Box
            
            // Draw Thread Lines
            final threadP = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 0.5;
            for(double x = -25; x < -15; x += 3) {
                 canvas.drawLine(Offset(x, -7), Offset(x, 7), threadP);
            }
        }

        // 2. Center: Circle with X
        canvas.drawCircle(Offset.zero, 13, paint);
        canvas.drawLine(const Offset(-9, -9), const Offset(9, 9), paint);
        canvas.drawLine(const Offset(-9, 9), const Offset(9, -9), paint);

        canvas.drawRect(rRightThin, paint); 
        canvas.drawRect(rRightBox, paint); 
        
        break;

      case 'stop_valve':
        // Stop Valve (Symmetrical Male Threads)
        // Check connectivity to hide lines on BOTH sides
        bool hideLeft = false;
        bool hideRight = false;
        
        Offset rotateVec(Offset v, double deg) {
             final rad = deg * 3.14159 / 180.0;
             final c = math.cos(rad);
             final s = math.sin(rad);
             return Offset(v.dx * c - v.dy * s, v.dx * s + v.dy * c);
        }
        
        final myPos = pos;
        final tipL = myPos + rotateVec(const Offset(-25, 0), rotation);
        final tipR = myPos + rotateVec(const Offset(25, 0), rotation); // Symmetric Tip position
        
        for (final other in elements) {
             if (other.id == element.id) continue;
             final otherPos = Offset(other.x, other.y);
             if ((otherPos - tipL).distance < 30) hideLeft = true;
             if ((otherPos - tipR).distance < 30) hideRight = true;
        }

        final rLeftThread = const Rect.fromLTWH(-25, -7, 10, 14);
        final rLeftNeck = const Rect.fromLTWH(-15, -4, 2, 8); // -15 to -13 Connection
        final rRightNeck = const Rect.fromLTWH(13, -4, 2, 8); // 13 to 15 Connection
        final rRightThread = const Rect.fromLTWH(15, -7, 10, 14);

        if (!isGhost) {
             paint.color = Colors.white;
             paint.style = PaintingStyle.fill;
             canvas.drawCircle(Offset.zero, 13, paint);
             canvas.drawRect(rLeftThread, paint);
             canvas.drawRect(rRightThread, paint);
             canvas.drawRect(rLeftNeck, paint);
             canvas.drawRect(rRightNeck, paint);
        }

        paint.color = color;
        paint.style = PaintingStyle.stroke;

        // 1. Left Thread
        if (hideLeft) {
             // Open Box ']'
             canvas.drawLine(rLeftThread.topLeft, rLeftThread.topRight, paint);
             canvas.drawLine(rLeftThread.bottomLeft, rLeftThread.bottomRight, paint);
             canvas.drawLine(rLeftThread.topRight, rLeftThread.bottomRight, paint);
        } else {
             canvas.drawRect(rLeftThread, paint);
             // Threads
             final threadP = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 0.5;
             for(double x = -25; x < -15; x += 3) {
                  canvas.drawLine(Offset(x, -7), Offset(x, 7), threadP);
             }
        }
        
        // Necks (Always drawn)
        canvas.drawRect(rLeftNeck, paint);
        canvas.drawRect(rRightNeck, paint);

        // 2. Right Thread
        if (hideRight) {
             // Open Box '[' (Skip right line)
             canvas.drawLine(rRightThread.topLeft, rRightThread.topRight, paint);
             canvas.drawLine(rRightThread.bottomLeft, rRightThread.bottomRight, paint);
             canvas.drawLine(rRightThread.topLeft, rRightThread.bottomLeft, paint);
        } else {
             canvas.drawRect(rRightThread, paint);
             // Threads
             final threadP = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 0.5;
             for(double x = 15; x < 25; x += 3) {
                  canvas.drawLine(Offset(x, -7), Offset(x, 7), threadP);
             }
        }

        // 3. Center
        canvas.drawCircle(Offset.zero, 13, paint);
        canvas.drawLine(const Offset(-9, -9), const Offset(9, 9), paint);
        canvas.drawLine(const Offset(-9, 9), const Offset(9, -9), paint);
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
    for (double y = -2500; y <= 2500; y += gridSize) {
      canvas.drawLine(Offset(-2500, y), Offset(2500, y), paint);
    }
  }

  void _drawLabel(Canvas canvas, DrawingElement element) {
      if (element.labelX == null || element.labelY == null) return;
      
      final labelPos = Offset(element.labelX!, element.labelY!);
      final elementCenter = Offset(element.x, element.y);
      final labelWorldPos = elementCenter + labelPos;
      
      final paint = Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..strokeJoin = StrokeJoin.round; // ROUND JOIN
        
      // 1. Prepare Text Dimensions for Underline
      String name = element.labelText ?? '';
      if (name.isEmpty) {
           // Lookup Material Logic
           if (element.materialMasterId != null) {
                final mat = allMaterials.firstWhere((m) => m.id == element.materialMasterId, orElse: () => MaterialMaster(id: -1, name: '', category: '', size: '', shapeData: {}));
                if (mat.id != -1) name = '${mat.name} ${mat.size}';
           }
           if (name.isEmpty) {
               final rawName = element.properties['name'] ?? '';
               final size = element.properties['size'] ?? '';
               name = '$rawName $size';
           }
      }
      
      
      final fontSize = (element.properties['fontSize'] as num? ?? 15).toDouble();

      final textSpan = TextSpan(
        text: name,
        style: TextStyle(color: Colors.black, fontSize: fontSize),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      
      final textWidth = textPainter.width;
      final extraLineLen = 10.0; // Extend by 10px
      final textHeight = textPainter.height; 
      
      // Note: Text is drawn by Overlay Widget at (labelWorldPos.dx, labelWorldPos.dy - 20)
      // Wait, in build() we used: top: labelPos.dy - 20.
      // So the "Anchor Point" (labelWorldPos) is roughly the Bottom-Left of the text.
      // Let's verify the Overlay placement logic in build():
      // top: labelPos.dy - 20
      // If labelPos is the anchor, the text sits 20px ABOVE it.
      // So labelWorldPos is effectively the "Underline Level".
      
      // 2. Draw Leader Line (Unified Path)
      // Skip for Pipes (No leader line)
      if (element.type == 'pipe') return;

      final path = Path();
      
      // Calculate Bounding Box Size based on Type
      Size boxSize = _getBoundingSize(element);
      
      // Calculate Intersection Point (Center-Axis Anchor)
      // User Request: Fix X-axis to center, Flexible Y (Top/Bottom)
      final startOffset = _getCenterAnchor(boxSize, labelPos);
      final start = elementCenter + startOffset;
      
      path.moveTo(start.dx, start.dy);
      
      // Dynamic Side Switching
      // Check relative position of label center vs element center
      // element.labelX is top-left offset. 
      final labelCenterX = element.labelX! + textWidth / 2;
      final bool isRight = labelCenterX >= 0; 

      if (isRight) {
          // Label is Right: Connect to Left side of text
          path.lineTo(labelWorldPos.dx, labelWorldPos.dy);
          path.lineTo(labelWorldPos.dx + textWidth + extraLineLen, labelWorldPos.dy);
      } else {
          // Label is Left: Connect to Right side of text
          path.lineTo(labelWorldPos.dx + textWidth, labelWorldPos.dy);
          path.lineTo(labelWorldPos.dx - extraLineLen, labelWorldPos.dy);
      }
      
      canvas.drawPath(path, paint);
  }

  Size _getBoundingSize(DrawingElement element) {
    // Define approximate visual bounding boxes for different shapes
    // These sizes are "Diameter" (Full Width/Height)
    switch (element.type) {
      case 'valve':
      case 'stop_valve':
        return const Size(60, 30); // Rectangular (Wide)
      case 'shimoku':
         return const Size(30, 40); // Rectangular (Tall)
      case 'eras_male':
      case 'eras_female':
      case 'eras_meter':
         return const Size(40, 40); 
      case 'elbow':
      case 'elbow_45':
         return const Size(50, 50); // L-shape bounding box
      case 'cheese':
         return const Size(50, 50);
      case 'socket':
      case 'reducer':
         return const Size(50, 26); // Long cylinder
      default:
         return const Size(40, 40); // Default Square
    }
  }

  Offset _getCenterAnchor(Size boxSize, Offset target) {
    // User Request: "X-axis fixed to center. Y-axis flexible."
    // Logic: Always start from X=0 (Center). 
    // Y is Top Edge (-halfH) if Label is Above, Bottom Edge (+halfH) if Label is Below.
    
    final halfH = boxSize.height / 2;
    
    // Determine Top/Bottom based on Label Position (target.dy)
    // -y is Up, +y is Down
    final isAbove = target.dy < 0;
    
    final iy = isAbove ? -halfH : halfH;
    final padding = 5.0;
    
    // Apply Padding outwards
    final finalY = isAbove ? iy - padding : iy + padding;
    
    return Offset(0, finalY);
  }

  @override
  bool shouldRepaint(covariant DrawingPainter oldDelegate) {
    return true; 
  }
}
