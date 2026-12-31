import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/kids_service.dart';

class ColouringScreen extends StatelessWidget {
  final KidsGroup group;
  final List<Map<String, dynamic>> pictures;

  const ColouringScreen({
    super.key,
    required this.group,
    required this.pictures,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: group.color,
        foregroundColor: group.onColor,
        title: const Text('Colouring pictures'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.85,
            ),
            itemCount: pictures.length,
            itemBuilder: (context, i) {
              final p = pictures[i];
              final title = p['title'] as String;
              final url = KidsService.pictureUrl(p['image_path'] as String);
              return Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Get.to(
                    () => _PictureViewer(
                      group: group,
                      title: title,
                      path: p['image_path'] as String,
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: Image.network(
                          url,
                          width: double.infinity,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stack) => const Center(
                            child: Text('🖍️', style: TextStyle(fontSize: 40)),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PictureViewer extends StatelessWidget {
  final KidsGroup group;
  final String title;
  final String path;

  const _PictureViewer({
    required this.group,
    required this.title,
    required this.path,
  });

  Future<void> open(String link) async {
    final ok = await KidsService.openLink(link);
    if (!ok) {
      Get.snackbar(
        'Oops',
        "That picture couldn't be opened.",
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = KidsService.pictureUrl(path);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: group.color,
        foregroundColor: group.onColor,
        title: Text(title),
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              color: Colors.white,
              width: double.infinity,
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: Image.network(url, fit: BoxFit.contain),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Download the picture and print it. '
                    'Then colour it with crayons! 🖍️',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: FilledButton.icon(
                            onPressed: () => open(
                              KidsService.pictureDownloadUrl(path, title),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: group.color,
                              foregroundColor: group.onColor,
                            ),
                            icon: const Icon(Icons.download),
                            label: const Text(
                              'Download',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: OutlinedButton.icon(
                            onPressed: () => open(url),
                            icon: const Icon(Icons.print_outlined),
                            label: const Text('Open to print'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
