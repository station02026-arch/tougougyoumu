import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../drawing/presentation/drawing_screen.dart';
import '../../photos/presentation/photo_list_screen.dart';
import '../../daily_reports/presentation/daily_report_list_screen.dart';
import '../data/project_repository.dart';

class ProjectListScreen extends ConsumerWidget {
  const ProjectListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    print('DEBUG: ProjectListScreen build');
    final projectsValue = ref.watch(fetchProjectsProvider);
    print('DEBUG: projectsValue: $projectsValue');

    return Scaffold(
      appBar: AppBar(
        title: const Text('工事一覧'),
      ),
      body: projectsValue.when(
        data: (projects) {
          if (projects.isEmpty) {
            return const Center(child: Text('工事がありません'));
          }
          return ListView.builder(
            itemCount: projects.length,
            itemBuilder: (context, index) {
              final project = projects[index];
              return ListTile(
                title: Text(project.name),
                subtitle: Text(project.address ?? '住所未登録'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.camera_alt),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) =>
                                PhotoListScreen(project: project),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.assignment),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) =>
                                DailyReportListScreen(project: project),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => DrawingScreen(project: project),
                    ),
                  );
                },
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('エラーが発生しました: $error')),
      ),
    );
  }
}
