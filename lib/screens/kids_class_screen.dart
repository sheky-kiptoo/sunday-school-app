import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/kids_service.dart';
import '../services/sunday_service.dart';
import '../theme.dart';
import 'memory_game_screen.dart';

class KidsClassScreen extends StatefulWidget {
  final KidsGroup group;

  const KidsClassScreen({super.key, required this.group});

  @override
  State<KidsClassScreen> createState() => _KidsClassScreenState();
}

class _KidsClassScreenState extends State<KidsClassScreen> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    future = KidsService.lessons(widget.group.id);
  }

  void reload() {
    setState(() {
      future = KidsService.lessons(widget.group.id);
    });
  }

  String clean(dynamic v) => ((v as String?) ?? '').trim();

  Future<void> watch(String link) async {
    final ok = await KidsService.openLink(link);
    if (!ok) {
      Get.snackbar(
        'Oops',
        "That link couldn't be opened.",
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  Widget label(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
          color: AppColors.navy,
        ),
      ),
    );
  }

  Widget lessonCard(Map<String, dynamic> l, {required bool open}) {
    final scripture = clean(l['scripture']);
    final verse = clean(l['memory_verse']);
    final story = clean(l['kids_summary']);
    final link = clean(l['video_url']);
    final date = SundayService.prettyDate(
      DateTime.parse(l['service_date'] as String),
    );

    return Card(
      child: ExpansionTile(
        initiallyExpanded: open,
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        title: Text(
          l['title'] as String,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.navy,
          ),
        ),
        subtitle: Text(date),
        children: [
          if (scripture.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                '📖 $scripture',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (story.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                story,
                style: const TextStyle(fontSize: 18, height: 1.5),
              ),
            ),
          if (verse.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'MEMORY VERSE ⭐',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    verse,
                    style: const TextStyle(
                      fontSize: 20,
                      fontStyle: FontStyle.italic,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          if (story.isEmpty && verse.isEmpty && link.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Ask your teacher about this lesson 😊',
                style: TextStyle(fontSize: 17),
              ),
            ),
          if (link.isNotEmpty)
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                onPressed: () => watch(link),
                icon: const Icon(Icons.play_circle_outline),
                label: const Text(
                  'Watch & sing 🎵',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          if (link.isNotEmpty && verse.isNotEmpty) const SizedBox(height: 10),
          if (verse.isNotEmpty)
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () => Get.to(
                  () =>
                      MemoryGameScreen(verse: verse, classId: widget.group.id),
                ),
                icon: const Icon(Icons.extension_outlined),
                label: const Text(
                  'Play the memory game 🧩',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.group.emoji} ${widget.group.name}')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Oops! Ask a grown-up to check the internet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 18),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: reload,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final lessons = snapshot.data!;
          if (lessons.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No lessons here yet.\nCome back on Sunday! 🌈',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20),
                ),
              ),
            );
          }

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  label('LATEST LESSON'),
                  lessonCard(lessons.first, open: true),
                  if (lessons.length > 1) ...[
                    label('EARLIER LESSONS'),
                    for (final l in lessons.skip(1)) lessonCard(l, open: false),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
