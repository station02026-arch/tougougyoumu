import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

part 'daily_report_repository.g.dart';

@Riverpod(keepAlive: true)
DailyReportRepository dailyReportRepository(Ref ref) {
  return DailyReportRepository(Supabase.instance.client);
}

class DailyReportRepository {
  final SupabaseClient _client;

  DailyReportRepository(this._client);

  // Fetch reports for a project
  Future<List<Map<String, dynamic>>> getReports(int projectId) async {
    try {
      final data = await _client
          .from('daily_reports')
          .select('*')
          .eq('project_id', projectId)
          .order('work_date', ascending: false);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      throw Exception('Failed to fetch reports: $e');
    }
  }

  // Create a new report
  Future<void> createReport({
    required int projectId,
    required DateTime workDate,
    required double laborHours,
    required int extraCost,
    required String workDescription,
    bool completionFlag = false,
  }) async {
    try {
      await _client.from('daily_reports').insert({
        'project_id': projectId,
        'reporter_id': _client.auth.currentUser!.id,
        'work_date': workDate.toIso8601String().split('T')[0], // YYYY-MM-DD
        'labor_hours': laborHours,
        'extra_cost': extraCost,
        'work_description': workDescription,
        'completion_flag': completionFlag,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('Error creating report: $e');
      throw Exception('Failed to create report: $e');
    }
  }
}
