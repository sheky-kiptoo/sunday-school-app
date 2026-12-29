import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/admin_service.dart';
import '../services/sunday_service.dart';
import '../theme.dart';

class RosterTab extends StatefulWidget {
  const RosterTab({super.key});

  @override
  State<RosterTab> createState() => _RosterTabState();
}

class _RosterTabState extends State<RosterTab> {
  late DateTime month;
  late Future<Map<String, dynamic>> future;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    month = DateTime(now.year, now.month, 1);
    future = load();
  }

  Future<Map<String, dynamic>> load() async {
    final classes = await AdminService.classesWithAges();
    final teachers = await AdminService.allTeachers();
    final assignments = await AdminService.assignmentsFor(month);
    return {
      'classes': classes,
      'teachers': teachers,
      'assignments': assignments,
    };
  }

  void reload() {
    setState(() {
      future = load();
    });
  }

  void changeMonth(int delta) {
    setState(() {
      month = DateTime(month.year, month.month + delta, 1);
      future = load();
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

  Future<void> assign(int classId, String? teacherId) async {
    try {
      await AdminService.setRoster(
        month: month,
        classId: classId,
        teacherId: teacherId,
      );
      reload();
      message('Roster', 'Saved');
    } catch (e) {
      reload();
      message('Could not save', 'Check your internet and try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    tooltip: 'Previous month',
                    onPressed: () => changeMonth(-1),
                  ),
                  Expanded(
                    child: Text(
                      SundayService.monthYear(month),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    tooltip: 'Next month',
                    onPressed: () => changeMonth(1),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<Map<String, dynamic>>(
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

                  final classes =
                      snapshot.data!['classes'] as List<Map<String, dynamic>>;
                  final teachers =
                      snapshot.data!['teachers'] as List<Map<String, dynamic>>;
                  final assignments =
                      snapshot.data!['assignments']
                          as List<Map<String, dynamic>>;

                  final classNames = <int, String>{
                    for (final c in classes)
                      c['id'] as int: c['name'] as String,
                  };
                  // teacher id -> the class they already have this month
                  final teacherClass = <String, int>{
                    for (final a in assignments)
                      a['teacher_id'] as String: a['class_id'] as int,
                  };

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: Text(
                          'Choose who teaches each class this month. '
                          "Teachers appear here once they've set their name "
                          'under Profile.',
                          style: TextStyle(color: Colors.black54),
                        ),
                      ),
                      for (final c in classes)
                        Builder(
                          builder: (context) {
                            final classId = c['id'] as int;
                            String current = '';
                            for (final a in assignments) {
                              if (a['class_id'] == classId) {
                                current = a['teacher_id'] as String;
                                break;
                              }
                            }
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c['name'] as String,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    DropdownButtonFormField<String>(
                                      key: ValueKey(
                                        '${month.toIso8601String()}-$classId-$current',
                                      ),
                                      initialValue: current,
                                      isExpanded: true,
                                      items: [
                                        const DropdownMenuItem<String>(
                                          value: '',
                                          child: Text('Not assigned'),
                                        ),
                                        for (final t in teachers)
                                          DropdownMenuItem<String>(
                                            value: t['id'] as String,
                                            child: Text(() {
                                              final name =
                                                  t['full_name'] as String;
                                              final other =
                                                  teacherClass[t['id']
                                                      as String];
                                              if (other != null &&
                                                  other != classId) {
                                                return '$name (now in ${classNames[other]})';
                                              }
                                              return name;
                                            }()),
                                          ),
                                      ],
                                      onChanged: (v) => assign(
                                        classId,
                                        (v == null || v.isEmpty) ? null : v,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
