import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

part 'photo_repository.g.dart';

@Riverpod(keepAlive: true)
PhotoRepository photoRepository(Ref ref) {
  return PhotoRepository(Supabase.instance.client);
}

class PhotoRepository {
  final SupabaseClient _client;

  PhotoRepository(this._client);

  // Upload photo to storage and save metadata to database
  Future<void> uploadPhoto({
    required File imageFile,
    required String projectId,
    required String fileName,
    required Map<String, dynamic> blackboardData,
  }) async {
    try {
      // 1. Upload file to Storage
      final fileExt = fileName.split('.').last;
      final filePath = '$projectId/$fileName';
      
      await _client.storage.from('photos').upload(
        filePath,
        imageFile,
        fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
      );

      // 2. Get Public URL (or signed URL)
      final imageUrl = _client.storage.from('photos').getPublicUrl(filePath);

      // 3. Save Metadata to DB
      await _client.from('photos').insert({
        'project_id': int.parse(projectId),
        'storage_path': filePath,
        'url': imageUrl,
        'blackboard_data': blackboardData,
        'taken_at': DateTime.now().toIso8601String(),
        'created_by': _client.auth.currentUser!.id,
      });
      
    } catch (e) {
      print('Error uploading photo: $e');
      throw Exception('Failed to upload photo: $e');
    }
  }

  // Fetch photos for a project
  Future<List<Map<String, dynamic>>> getPhotos(String projectId) async {
    try {
      final data = await _client
          .from('photos')
          .select('*')
          .eq('project_id', projectId)
          .order('taken_at', ascending: false);
      
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      print('Error fetching photos: $e');
      throw Exception('Failed to fetch photos: $e');
    }
  }
}
