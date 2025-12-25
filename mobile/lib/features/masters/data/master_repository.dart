import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/material_master.dart';

part 'master_repository.g.dart';

@riverpod
MasterRepository masterRepository(MasterRepositoryRef ref) {
  return MasterRepository(Supabase.instance.client);
}

class MasterRepository {
  final SupabaseClient _client;

  MasterRepository(this._client);

  Future<List<MaterialMaster>> getMaterials() async {
    // Join materials -> product_models -> drawing_families -> drawing_masters, drawing_menu_groups
    final response = await _client
        .from('materials')
        .select('*, product_models(*, drawing_families(*, drawing_masters(*), drawing_menu_groups(*)))') 
        .order('id', ascending: true);
    
    return (response as List).map((e) {
      final data = Map<String, dynamic>.from(e);
      final model = data['product_models'];

      // Flatten Model Data into Material Data
      if (model != null && model is Map) {
         data['name'] = model['name'];
         data['category'] = model['category'];
         
         // Drawing Logic: Family -> Variant (Master)
         final family = model['drawing_families'];
         
         if (family != null && family is Map) {
             // Map Menu Group
             final menuGroup = family['drawing_menu_groups'];
             if (menuGroup != null && menuGroup is Map) {
                 data['menu_group_id'] = menuGroup['id'];
                 data['menu_group_name'] = menuGroup['name'];
                 data['menu_group_icon'] = menuGroup['icon_key'];
                 data['group_sort_order'] = menuGroup['sort_order'] ?? 0;
                 data['row_index'] = menuGroup['row_index'] ?? 1;
             }

             final masters = family['drawing_masters'];
             // Find matching variant
             if (masters != null && masters is List && masters.isNotEmpty) {
                 final materialSize = data['size'];
                 
                 // 0. Prefer Manual Override (if set in Web)
                 var selectedMaster;
                 if (data['drawing_master_id'] != null) {
                     selectedMaster = masters.firstWhere(
                         (m) => m['id'] == data['drawing_master_id'],
                         orElse: () => null
                     );
                 }

                 // 1. Try exact size match
                 if (selectedMaster == null) {
                     selectedMaster = masters.firstWhere(
                        (m) => m['size'] == materialSize,
                        orElse: () => null,
                     );
                 }

                 // 2. Fallback to default (size is null)
                 selectedMaster ??= masters.firstWhere(
                    (m) => m['size'] == null,
                    orElse: () => null,
                 );

                  if (selectedMaster != null) {
                       data['drawing_master_id'] = selectedMaster['id']; 
                       data['display_name'] = selectedMaster['display_name']; // Map display_name

                       // Inherit shape_data if empty
                       final materialShape = data['shape_data'];
                       if (materialShape == null || (materialShape is Map && materialShape.isEmpty)) {
                          data['shape_data'] = selectedMaster['shape_data'];
                       }
                       
                       // Inherit connection_rules if empty
                       final materialRules = data['connection_rules'];
                       if (materialRules == null || (materialRules is Map && materialRules.isEmpty)) {
                          // [Dynamic Size Substitution]
                          var rules = Map<String, dynamic>.from(selectedMaster['connection_rules'] ?? {});
                          
                          // Check if we need to substitution
                          if (rules['ports'] != null && rules['ports'] is List) {
                              final ports = List<Map<String, dynamic>>.from(
                                  (rules['ports'] as List).map((p) => Map<String, dynamic>.from(p))
                              );
                              
                              final materialSize = data['size']?.toString() ?? '';
                              
                              for (var i = 0; i < ports.length; i++) {
                                  // If port size is empty/null, substitute material size
                                  final pSize = ports[i]['size']?.toString();
                                  if (pSize == null || pSize.isEmpty) {
                                      ports[i]['size'] = materialSize;
                                  }
                              }
                              rules['ports'] = ports;
                          }
                          
                          data['connection_rules'] = rules;
                       }
                  }
             }
         }
      }

      // Check for Direct Link (Variant Override) - if drawing_master_id exists on material but no display_name yet
      // Ideally we should join drawing_masters on materials too, but currently joined only on family.
      // If we implement fetching drawing_masters directly on materials later, we might get display_name directly.
      // For now, if the Family logic above found a master, we used its display_name.
      // If the Material has a Manual Override ID (new feature I just added), we need to fetch that master's display_name.
      // BUT current query: materials -> product_models ...
      // If drawing_master_id is set on materials, we might not have the master data unless we fetch it.
      // Let's rely on the fact that for Eras, we usually go through Family logic which I just updated.
      // Wait, Eras uses `eras_male` master via Family. So logic above covers it.
      // Only "Variant Override" needs care if it points to a NON-Family master?
      // For Eras, we assign "Eras Male" master to the variant. That master belongs to "Eras Family"?
      // If so, the lookup above via `masters.firstWhere` works IF the override ID is in the same family.
      // If override ID points to a DIFFERENT family's master, existing logic fails.
      // However, usually we assign variants within the family. "Eras Male" is a master in "Eras" family.
      // So the existing logic: `masters.firstWhere((m) => m['id'] == data['drawing_master_id'])` would serve us better?
      // Currently logic finds by SIZE. 
      // If I set `drawing_master_id` manually in Web, I want THAT master.
      // I should update logic to prefer `drawing_master_id` if set.
      
      // Let's refine the logic inside the block.
      
      return MaterialMaster.fromJson(data);
    }).toList();
  }
}

@riverpod
Future<List<MaterialMaster>> materials(MaterialsRef ref) async {
  final repository = ref.watch(masterRepositoryProvider);
  return repository.getMaterials();
}
