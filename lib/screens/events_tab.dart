import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/event_service.dart';
import '../services/sunday_service.dart';
import '../theme.dart';
import '../widgets/event_widgets.dart';
import 'event_form_screen.dart';

class EventsTab extends StatefulWidget {
  const EventsTab({super.key});

  @override
  State<EventsTab> createState() => _EventsTabState();
}

class _EventsTabState extends State<EventsTab> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    future = EventService.all();
  }

  void reload() {
    setState(() {
      future = EventService.all();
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

  Future<void> openForm([Map<String, dynamic>? event]) async {
    final changed = await Get.to<bool>(() => EventFormScreen(event: event));
    if (changed == true) reload();
  }

  Future<void> approve(String id) async {
    try {
      await EventService.approve(id);
      reload();
      message('Event', 'Approved. Teachers can now see it.');
    } catch (e) {
      message('Could not approve', 'Check your internet and try again.');
    }
  }

  Widget eventCard(Map<String, dynamic> e) {
    final approved = e['status'] == 'approved';
    final details = eventDetails(e);
    final tags = [
      approved ? 'Approved' : 'Draft',
      if (e['audience'] == 'teachers') 'Teachers only',
    ].join('  •  ');

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => openForm(e),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DateTile(date: DateTime.parse(e['event_date'] as String)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e['title'] as String,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (details.isNotEmpty) Text(details),
                    const SizedBox(height: 4),
                    Text(
                      tags,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: approved ? AppColors.navy : AppColors.gold,
                      ),
                    ),
                  ],
                ),
              ),
              if (approved)
                const Icon(Icons.check_circle, color: AppColors.navy)
              else
                TextButton(
                  onPressed: () => approve(e['id'] as String),
                  child: const Text('Approve'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> group(String heading, List<Map<String, dynamic>> list) {
    if (list.isEmpty) return [];
    return [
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
      for (final e in list) eventCard(e),
    ];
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
        label: const Text('New event'),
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

              final events = snapshot.data!;
              if (events.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No events yet.\nTap "New event" to add the first one.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              final today = SundayService.dbDate(DateTime.now());
              final upcoming = events
                  .where(
                    (e) => (e['event_date'] as String).compareTo(today) >= 0,
                  )
                  .toList();
              final past = events
                  .where(
                    (e) => (e['event_date'] as String).compareTo(today) < 0,
                  )
                  .toList()
                  .reversed
                  .toList();

              return RefreshIndicator(
                onRefresh: () async => reload(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  children: [
                    ...group('COMING UP', upcoming),
                    ...group('PAST', past),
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
