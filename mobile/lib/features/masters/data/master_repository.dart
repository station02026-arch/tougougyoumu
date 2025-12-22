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
    final response = await _client
        .from('materials')
        .select('*, drawing_masters(*)')
        .order('id', ascending: true);
    
    return (response as List).map((e) {
      final data = Map<String, dynamic>.from(e);
      final drawingMaster = data['drawing_masters'];
      
      // If linked to a Drawing Master, use its data as default
      if (drawingMaster != null && drawingMaster is Map) {
         // Use drawing master's shape_data if materials' is empty/null
         final materialShape = data['shape_data'];
         if (materialShape == null || (materialShape is Map && materialShape.isEmpty)) {
            data['shape_data'] = drawingMaster['shape_data'];
         }

         // Use drawing master's connection_rules if materials' is empty/null
         final materialRules = data['connection_rules'];
         if (materialRules == null || (materialRules is Map && materialRules.isEmpty)) {
            data['connection_rules'] = drawingMaster['connection_rules'];
         }
      }

      return MaterialMaster.fromJson(data);
    }).toList();
  }
}

@riverpod
Future<List<MaterialMaster>> materials(MaterialsRef ref) async {
  final repository = ref.watch(masterRepositoryProvider);
  return repository.getMaterials();
}
