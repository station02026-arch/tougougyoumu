import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/drawing_element.dart';

part 'drawing_repository.g.dart';

@riverpod
DrawingRepository drawingRepository(Ref ref) {
  return DrawingRepository(Supabase.instance.client);
}

class DrawingRepository {
  final SupabaseClient _client;

  DrawingRepository(this._client);

  Future<void> saveDrawing({
    required int projectId,
    required List<DrawingElement> elements,
  }) async {
    // Convert elements to JSON
    final elementsJson = elements.map((e) => e.toJson()).toList();

    // Use upsert to handle both insert and update atomically
    try {
      await _client.from('drawings').upsert(
        {
          'project_id': projectId,
          'type': 'plumbing',
          'drawing_data': elementsJson,
          // 'updated_at': DateTime.now().toIso8601String(), // If you have updated_at column
        },
        onConflict: 'project_id', // Assuming unique constraint on project_id
      );
    } catch (e) {
      // Fallback: If upsert fails (e.g. no unique index), try update then insert
      final existing = await _client.from('drawings').select('id').eq('project_id', projectId).maybeSingle();
      if (existing != null) {
         await _client.from('drawings').update({
            'drawing_data': elementsJson,
            'type': 'plumbing',
         }).eq('id', existing['id']);
      } else {
         await _client.from('drawings').insert({
            'project_id': projectId,
            'type': 'plumbing',
            'drawing_data': elementsJson,
         });
      }
    }
  }


  Future<List<DrawingElement>> fetchDrawing(String projectId) async {
    try {
      final response = await _client
          .from('drawings')
          .select('drawing_data')
          .eq('project_id', projectId)
          .maybeSingle();

      if (response == null || response['drawing_data'] == null) {
        return [];
      }

      final data = response['drawing_data'] as List;
      return data.map((e) => DrawingElement.fromJson(e)).toList();
    } catch (e) {
      print('Error loading drawing: $e');
      return []; // Return empty on error or handle gracefully
    }
  }
}
