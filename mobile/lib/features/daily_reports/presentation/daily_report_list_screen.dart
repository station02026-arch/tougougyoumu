import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../projects/domain/project.dart';
import '../data/daily_report_repository.dart';
import 'daily_report_form_screen.dart';

class DailyReportListScreen extends ConsumerStatefulWidget {
  final Project project;

  const DailyReportListScreen({super.key, required this.project});

  @override
  ConsumerState<DailyReportListScreen> createState() => _DailyReportListScreenState();
}

class _DailyReportListScreenState extends ConsumerState<DailyReportListScreen> {
  late Future<List<Map<String, dynamic>>> _reportsFuture;

  @override
  void initState() {
    super.initState();
    _fetchReports();
  }

  void _fetchReports() {
    setState(() {
      _reportsFuture = ref.read(dailyReportRepositoryProvider).getReports(widget.project.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.project.name}の日報'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _reportsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('エラー: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('日報はまだありません。'));
          }

          final reports = snapshot.data!;
          return ListView.builder(
            itemCount: reports.length,
            itemBuilder: (context, index) {
              final report = reports[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  title: Text('作業日: ${report['work_date']}'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('作業内容: ${report['work_description'] ?? 'なし'}'),
                      Text('作業時間: ${report['labor_hours']}h / 経費: ¥${report['extra_cost']}'),
                    ],
                  ),
                  trailing: report['completion_flag'] == true
                      ? const Icon(Icons.check_circle, color: Colors.green)
                      : null,
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => DailyReportFormScreen(project: widget.project),
            ),
          );
          if (result == true) {
            _fetchReports();
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
