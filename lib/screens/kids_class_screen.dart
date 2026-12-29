import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/kids_service.dart';
import '../services/sunday_service.dart';
import 'colouring_screen.dart';
import 'memory_game_screen.dart';
import 'word_search_screen.dart';

const _ink = Color(0xFF263238);
const _inkSoft = Color(0xFF455A64);

class KidsClassScreen extends StatefulWidget {
  final KidsGroup group;

  const KidsClassScreen({super.key, required this.group});

  @override
  State<KidsClassScreen> createState() => _KidsClassScreenState();
}

class _KidsClassScreenState extends State<KidsClassScreen> {
  late Future<Map<String, dynamic>> future;
  int current = 0; // 0 = the latest lesson

  @override
  void initState() {
    super.initState();
    future = load();
  }

  Future<Map<String, dynamic>> load() async {
    final lessons = await KidsService.lessons(widget.group.id);
    var pictures = <Map<String, dynamic>>[];
    try {
      pictures = await KidsService.coloring(widget.group.id);
    } catch (_) {
      // Colouring pages are optional, so the rest still works without them
    }
    return {'lessons': lessons, 'pictures': pictures};
  }

  void reload() {
    setState(() {
      current = 0;
      future = load();
    });
  }

  String clean(dynamic v) => ((v as String?) ?? '').trim();

  void soon() {
    Get.snackbar(
      'Coming soon',
      'Nothing here yet. Check back after Sunday! 😊',
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
    );
  }

  Future<void> chooseLesson(List<Map<String, dynamic>> lessons) async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(
              title: Text(
                'Choose a lesson',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
            for (var i = 0; i < lessons.length; i++)
              ListTile(
                leading: Text(i == 0 ? '⭐' : '📖', style: const TextStyle(fontSize: 24)),
                title: Text(lessons[i]['title'] as String),
                subtitle: Text(
                  SundayService.prettyDate(
                    DateTime.parse(lessons[i]['service_date'] as String),
                  ),
                ),
                selected: i == current,
                onTap: () => Navigator.pop(context, i),
              ),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => current = picked);
  }

  Widget banner(Map<String, dynamic>? lesson, int index) {
    final g = widget.group;
    final on = g.onColor;
    final label = lesson == null
        ? 'Hello, ${g.name}!'
        : index == 0
            ? "This week's lesson"
            : SundayService.prettyDate(
                DateTime.parse(lesson['service_date'] as String),
              );
    final scripture = lesson == null ? '' : clean(lesson['scripture']);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: g.color,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Text(g.emoji, style: const TextStyle(fontSize: 52)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 14, color: on)),
                const SizedBox(height: 4),
                Text(
                  lesson == null
                      ? 'Come back on Sunday for a new lesson 🌈'
                      : lesson['title'] as String,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: on,
                  ),
                ),
                if (scripture.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '📖 $scripture',
                      style: TextStyle(fontSize: 16, color: on),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget tile({
    required String emoji,
    required String title,
    required String subtitle,
    required Color color,
    required bool ready,
    required double width,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: width,
      child: Opacity(
        opacity: ready ? 1 : 0.55,
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: ready ? onTap : soon,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 40)),
                  const SizedBox(height: 10),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 13, color: _inkSoft),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.group;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: g.color,
        foregroundColor: g.onColor,
        title: Text('${g.emoji} ${g.name}'),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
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

          final lessons =
              snapshot.data!['lessons'] as List<Map<String, dynamic>>;
          final pictures =
              snapshot.data!['pictures'] as List<Map<String, dynamic>>;
          final index =
              lessons.isEmpty ? 0 : current.clamp(0, lessons.length - 1).toInt();
          final lesson = lessons.isEmpty ? null : lessons[index];

          final title = lesson == null ? '' : lesson['title'] as String;
          final scripture = lesson == null ? '' : clean(lesson['scripture']);
          final story = lesson == null ? '' : clean(lesson['kids_summary']);
          final verse = lesson == null ? '' : clean(lesson['memory_verse']);
          final words = lesson == null ? '' : clean(lesson['puzzle_words']);
          final videos = lesson == null
              ? <KidsVideo>[]
              : KidsService.parseVideos(clean(lesson['video_url']));
          final wordCount = WordSearchScreen.countFor(words, g.id);

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  banner(lesson, index),
                  if (lessons.length > 1)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => chooseLesson(lessons),
                        icon: const Icon(Icons.calendar_month),
                        label: const Text('Other weeks'),
                      ),
                    ),
                  if (verse.isNotEmpty)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1C7),
                        borderRadius: BorderRadius.circular(18),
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
                              color: _ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            verse,
                            style: const TextStyle(
                              fontSize: 20,
                              fontStyle: FontStyle.italic,
                              height: 1.4,
                              color: _ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, c) {
                      final w = (c.maxWidth - 12) / 2;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          tile(
                            emoji: '📖',
                            title: 'The story',
                            subtitle: story.isEmpty ? 'Coming soon' : 'Read it',
                            color: const Color(0xFFFFE9B0),
                            ready: story.isNotEmpty,
                            width: w,
                            onTap: () => Get.to(
                              () => _StoryPage(
                                group: g,
                                title: title,
                                scripture: scripture,
                                story: story,
                              ),
                            ),
                          ),
                          tile(
                            emoji: '🧩',
                            title: 'Memory game',
                            subtitle: verse.isEmpty ? 'Coming soon' : 'Fill the gaps',
                            color: const Color(0xFFD5F0DC),
                            ready: verse.isNotEmpty,
                            width: w,
                            onTap: () => Get.to(
                              () => MemoryGameScreen(verse: verse, classId: g.id),
                            ),
                          ),
                          tile(
                            emoji: '🎵',
                            title: 'Songs & videos',
                            subtitle: videos.isEmpty
                                ? 'Coming soon'
                                : '${videos.length} to watch',
                            color: const Color(0xFFD6E6FF),
                            ready: videos.isNotEmpty,
                            width: w,
                            onTap: () => Get.to(
                              () => _VideosPage(group: g, videos: videos),
                            ),
                          ),
                          tile(
                            emoji: '🔎',
                            title: 'Word search',
                            subtitle: wordCount == 0
                                ? 'Coming soon'
                                : '$wordCount words to find',
                            color: const Color(0xFFFFD9E0),
                            ready: wordCount > 0,
                            width: w,
                            onTap: () => Get.to(
                              () => WordSearchScreen(group: g, words: words),
                            ),
                          ),
                          tile(
                            emoji: '🖍️',
                            title: 'Colouring',
                            subtitle: pictures.isEmpty
                                ? 'Coming soon'
                                : '${pictures.length} pictures',
                            color: const Color(0xFFE9DCFF),
                            ready: pictures.isNotEmpty,
                            width: w,
                            onTap: () => Get.to(
                              () => ColouringScreen(group: g, pictures: pictures),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StoryPage extends StatelessWidget {
  final KidsGroup group;
  final String title;
  final String scripture;
  final String story;

  const _StoryPage({
    required this.group,
    required this.title,
    required this.scripture,
    required this.story,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: group.color,
        foregroundColor: group.onColor,
        title: const Text('The story'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: _ink,
                ),
              ),
              if (scripture.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '📖 $scripture',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                ),
              const SizedBox(height: 18),
              Text(story, style: const TextStyle(fontSize: 20, height: 1.6)),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _VideosPage extends StatelessWidget {
  final KidsGroup group;
  final List<KidsVideo> videos;

  const _VideosPage({required this.group, required this.videos});

  Future<void> open(String url) async {
    final ok = await KidsService.openLink(url);
    if (!ok) {
      Get.snackbar(
        'Oops',
        "That link couldn't be opened.",
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: group.color,
        foregroundColor: group.onColor,
        title: const Text('Songs & videos'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Tap to watch. Ask a grown-up to watch with you! 😊',
                style: TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 16),
              for (final v in videos)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SizedBox(
                    height: 64,
                    child: FilledButton.icon(
                      onPressed: () => open(v.url),
                      style: FilledButton.styleFrom(
                        backgroundColor: group.color,
                        foregroundColor: group.onColor,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                      ),
                      icon: const Icon(Icons.play_circle_fill, size: 30),
                      label: Text(
                        v.title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}