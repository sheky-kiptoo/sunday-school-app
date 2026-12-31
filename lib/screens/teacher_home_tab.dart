import 'package:flutter/material.dart';
import 'package:sunday_school_app/widgets/colouring_card.dart';

import '../services/sunday_service.dart';
import '../theme.dart';
import '../widgets/event_widgets.dart';
import '../widgets/greeting_header.dart';

import 'package:get/get.dart';

import 'notifications_screen.dart';

class TeacherHomeTab extends StatelessWidget {
  final String? name;
  final DateTime sunday;
  final int? classId;
  final String? className;
  final bool isCover;
  final bool pickedCover;
  final Map<String, dynamic>? lesson;
  final Future<void> Function() onRefresh;
  final VoidCallback onChooseCover;
  final VoidCallback onClearCover;
  final ValueChanged<int> onGoTo;

  final List<AppNotice> notices;
  final Widget? absenceCard;
  final List<Map<String, dynamic>> events;

  const TeacherHomeTab({
    super.key,
    required this.name,
    required this.sunday,
    required this.classId,
    required this.className,
    required this.isCover,
    required this.pickedCover,
    required this.lesson,
    required this.onRefresh,
    required this.onChooseCover,
    required this.onClearCover,
    required this.onGoTo,
    required this.notices,
    this.absenceCard,
    required this.events,
  });

  Widget lessonExtra(IconData icon, String title, dynamic value) {
    final text = ((value as String?) ?? '').trim();
    if (text.isEmpty) return const SizedBox.shrink();
    return ExpansionTile(
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColors.navy),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      childrenPadding: const EdgeInsets.only(bottom: 12),
      children: [Text(text, style: const TextStyle(fontSize: 16))],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bannerTitle = classId == null
        ? 'No class assigned yet'
        : isCover
        ? "You're covering $className"
        : "You're teaching $className";

    final soft = AppColors.background.withValues(alpha: 0.75);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sunday School'),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: Badge(
              isLabelVisible: notices.isNotEmpty,
              label: Text('${notices.length}'),
              child: const Icon(Icons.notifications_outlined),
            ),
            onPressed: () => Get.to(() => NotificationsScreen(items: notices)),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: onRefresh,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
                  child: GreetingHeader(name: name),
                ),

                // Banner
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        SundayService.prettyDate(sunday),
                        style: TextStyle(color: soft, fontSize: 15),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        bannerTitle,
                        style: const TextStyle(
                          color: AppColors.background,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (classId == null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Ask an admin to assign you a class, or pick '
                          "the class you're covering today.",
                          style: TextStyle(color: soft),
                        ),
                      ],
                    ],
                  ),
                ),

                Wrap(
                  children: [
                    TextButton.icon(
                      onPressed: onChooseCover,
                      icon: const Icon(Icons.swap_horiz),
                      label: Text(
                        classId == null
                            ? 'Covering a class today?'
                            : 'Covering a different class?',
                      ),
                    ),
                    if (pickedCover)
                      TextButton(
                        onPressed: onClearCover,
                        child: const Text('Back to my class'),
                      ),
                  ],
                ),

                // Lesson
                if (classId != null && lesson == null)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        "This Sunday's lesson hasn't been approved yet. "
                        'Check back soon.',
                      ),
                    ),
                  ),

                if (lesson != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lesson!['title'] as String,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.navy,
                            ),
                          ),
                          if (lesson!['scripture'] != null) ...[
                            const SizedBox(height: 4),
                            Text('Scripture: ${lesson!['scripture']}'),
                          ],
                          if (lesson!['memory_verse'] != null) ...[
                            const SizedBox(height: 16),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.gold.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'MEMORY VERSE',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    lesson!['memory_verse'] as String,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Text(
                            lesson!['content'] as String,
                            style: const TextStyle(fontSize: 16),
                          ),
                          const SizedBox(height: 8),
                          lessonExtra(
                            Icons.music_note,
                            'Song',
                            lesson!['song'],
                          ),
                          lessonExtra(
                            Icons.theater_comedy,
                            'Skit',
                            lesson!['skit'],
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 16),
                if (classId != null) ...[
                  TeacherColouringCard(classId: classId!, sunday: sunday),
                ],
                // Absence card
                if (absenceCard != null) ...[
                  absenceCard!,
                  const SizedBox(height: 16),
                ],

                UpcomingEventsCard(events: events),
                const SizedBox(height: 16),

                // Shortcuts to the other tabs
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: classId == null ? null : () => onGoTo(1),
                    icon: const Icon(Icons.checklist),
                    label: const Text(
                      'Take the register',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                SizedBox(
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: classId == null ? null : () => onGoTo(2),
                    icon: const Icon(Icons.send_outlined),
                    label: const Text(
                      'Finish & submit',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
