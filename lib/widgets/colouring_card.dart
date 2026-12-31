import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/kids_service.dart';
import '../services/sunday_service.dart';
import '../theme.dart';

class TeacherColouringCard extends StatefulWidget {
  final int classId;
  final DateTime sunday;

  const TeacherColouringCard({
    super.key,
    required this.classId,
    required this.sunday,
  });

  @override
  State<TeacherColouringCard> createState() => _TeacherColouringCardState();
}

class _TeacherColouringCardState extends State<TeacherColouringCard> {
  late Future<Map<String, dynamic>?> future;

  @override
  void initState() {
    super.initState();
    future = SundayService.colouringFor(widget.classId, widget.sunday);
  }

  @override
  void didUpdateWidget(TeacherColouringCard old) {
    super.didUpdateWidget(old);
    if (old.classId != widget.classId || old.sunday != widget.sunday) {
      future = SundayService.colouringFor(widget.classId, widget.sunday);
    }
  }

  Future<void> download(Map<String, dynamic> p) async {
    final link = KidsService.pictureDownloadUrl(
      p['image_path'] as String,
      p['title'] as String,
    );
    final ok = await KidsService.openLink(link);
    if (!ok) {
      Get.snackbar(
        'Could not download',
        'Check your internet and try again.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: future,
      builder: (context, snapshot) {
        final p = snapshot.data;
          if (p == null) {
            return const SizedBox.shrink(); // loading, none, or error
          }

        final young = widget.classId <= 2;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 84,
                    height: 84,
                    color: Colors.white,
                    child: Image.network(
                      KidsService.pictureUrl(p['image_path'] as String),
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stack) =>
                          const Icon(Icons.image_not_supported_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Colouring page',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy,
                        ),
                      ),
                      Text(p['title'] as String),
                      const SizedBox(height: 4),
                      Text(
                        young
                            ? 'Print it and bring it to class for the children to colour.'
                            : 'Optional: print it for the children to colour.',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: () => download(p),
                        icon: const Icon(Icons.download),
                        label: const Text('Download'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
