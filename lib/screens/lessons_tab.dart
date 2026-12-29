import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/admin_service.dart';
import '../services/sunday_service.dart';
import '../theme.dart';
import 'lesson_form_screen.dart';

class LessonsTab extends StatefulWidget {
  const LessonsTab({super.key});

  @override
  State<LessonsTab> createState() => _LessonsTabState();
}

class _LessonsTabState extends State<LessonsTab> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    future = AdminService.lessons();
  }

  void reload() {
    setState(() {
      future = AdminService.lessons();
    });
  }

  void message(String title, String text) {
    Get.snackbar(
      title,
      text,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
    );
  }

  Future<void> openForm([Map<String, dynamic>? lesson]) async {
    final saved = await Get.to<bool>(() => LessonFormScreen(lesson: lesson));
    if (saved == true) reload();
  }

  Future<void> approve(String id) async {
    try {
      await AdminService.approveLesson(id);
      reload();
      message('Lesson', 'Approved. Teachers can now see it.');
    } catch (e) {
      message('Could not approve', 'Check your internet and try again.');
    }
  }

  Future<void> approveAll(int count) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve all drafts?'),
        content: Text(
          '$count lesson(s) will become visible to teachers. '
          'Only do this after you have reviewed them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Approve all'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await AdminService.approveAllDrafts();
      reload();
      message('Lessons', 'All drafts approved.');
    } catch (e) {
      message('Could not approve', 'Check your internet and try again.');
    }
  }

  int byDateThenClass(Map<String, dynamic> a, Map<String, dynamic> b) {
    final c = (a['service_date'] as String).compareTo(
      b['service_date'] as String,
    );
    return c != 0 ? c : (a['class_id'] as int).compareTo(b['class_id'] as int);
  }

  Widget lessonCard(Map<String, dynamic> l) {
    final approved = l['status'] == 'approved';
    final className = (l['classes']?['name'] as String?) ?? '';
    return Card(
      child: ListTile(
        onTap: () => openForm(l),
        title: Text(
          l['title'] as String,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('$className  •  ${approved ? 'Approved' : 'Draft'}'),
        trailing: approved
            ? const Icon(Icons.check_circle, color: AppColors.navy)
            : TextButton(
                onPressed: () => approve(l['id'] as String),
                child: const Text('Approve'),
              ),
      ),
    );
  }

  List<Widget> buildGroup(String heading, List<Map<String, dynamic>> list) {
    if (list.isEmpty) return [];
    final widgets = <Widget>[
      Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Text(
          heading,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
            color: Colors.black54,
          ),
        ),
      ),
    ];
    String? lastDate;
    for (final l in list) {
      final date = l['service_date'] as String;
      if (date != lastDate) {
        lastDate = date;
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 2),
            child: Text(
              SundayService.prettyDate(DateTime.parse(date)),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.navy,
              ),
            ),
          ),
        );
      }
      widgets.add(lessonCard(l));
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(),
        elevation: 0,
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.background,
        icon: const Icon(Icons.add),
        label: const Text('New lesson'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Could not load. Check your internet.'),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: reload,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }

              final lessons = snapshot.data!;
              if (lessons.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No lessons yet.\nTap "New lesson" to add the first one.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              final today = SundayService.dbDate(DateTime.now());
              final upcoming =
                  lessons
                      .where(
                        (l) =>
                            (l['service_date'] as String).compareTo(today) >= 0,
                      )
                      .toList()
                    ..sort(byDateThenClass);
              final past = lessons
                  .where(
                    (l) => (l['service_date'] as String).compareTo(today) < 0,
                  )
                  .toList();
              final drafts = lessons
                  .where((l) => l['status'] == 'draft')
                  .length;

              return RefreshIndicator(
                onRefresh: () async => reload(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  children: [
                    if (drafts > 0)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.pending_actions),
                          title: Text('$drafts draft(s) waiting for approval'),
                          trailing: FilledButton(
                            onPressed: () => approveAll(drafts),
                            child: const Text('Approve all'),
                          ),
                        ),
                      ),
                    ...buildGroup('UPCOMING', upcoming),
                    ...buildGroup('PAST', past),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
