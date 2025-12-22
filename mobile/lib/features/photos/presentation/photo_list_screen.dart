import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'camera_screen.dart';
import '../../projects/domain/project.dart';
import '../data/photo_repository.dart';

// Provider to fetch photos
final photosProvider = FutureProvider.family<List<Map<String, dynamic>>, String>((ref, projectId) async {
  return ref.watch(photoRepositoryProvider).getPhotos(projectId);
});

class PhotoListScreen extends ConsumerWidget {
  final Project project;

  const PhotoListScreen({super.key, required this.project});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Project ID might be int in DB, but String in UI model. Ensure conversion.
    // In previous steps, we treated it as int in DB.
    final projectIdStr = project.id.toString();
    final photosAsync = ref.watch(photosProvider(projectIdStr));

    return Scaffold(
      appBar: AppBar(
        title: Text('${project.name} 写真台帳'),
      ),
      body: photosAsync.when(
        data: (photos) {
          if (photos.isEmpty) {
            return const Center(child: Text('写真がありません'));
          }
          return GridView.builder(
            padding: const EdgeInsets.all(8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: photos.length,
            itemBuilder: (context, index) {
              final photo = photos[index];
              return GestureDetector(
                onTap: () {
                   // Show full screen image (To be implemented)
                },
                child: Image.network(
                  photo['url'],
                  fit: BoxFit.cover,
                  errorBuilder: (ctx, err, stack) => const Icon(Icons.error),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('エラー: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => CameraScreen(projectId: projectIdStr),
            ),
          ).then((_) {
            // Refresh list when coming back
             ref.invalidate(photosProvider(projectIdStr));
          });
        },
        child: const Icon(Icons.camera_alt),
      ),
    );
  }
}
