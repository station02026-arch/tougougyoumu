import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/project.dart';

part 'project_repository.g.dart';

@riverpod
ProjectRepository projectRepository(Ref ref) {
  return ProjectRepository(Supabase.instance.client);
}

@riverpod
Future<List<Project>> fetchProjects(Ref ref) async {
  final repository = ref.watch(projectRepositoryProvider);
  return repository.getProjects();
}

class ProjectRepository {
  final SupabaseClient _client;

  ProjectRepository(this._client);

  Future<List<Project>> getProjects() async {
    print('DEBUG: getProjects called');
    try {
      final data = await _client
          .from('projects')
          .select()
          .order('created_at', ascending: false);
      print('DEBUG: getProjects data received: $data');
      
      return (data as List).map((json) => Project.fromJson(json)).toList();
    } catch (e) {
      print('DEBUG: getProjects error: $e');
      rethrow;
    }
  }
}
