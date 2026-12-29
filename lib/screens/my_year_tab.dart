import 'package:flutter/material.dart';
import '../services/report_service.dart';
import '../services/sunday_service.dart';
import '../theme.dart';
import '../widgets/report_widgets.dart';

class MyYearTab extends StatefulWidget {
  const MyYearTab({super.key});

  @override
  State<MyYearTab> createState() => _MyYearTabState();
}

class _MyYearTabState extends State<MyYearTab> {
  final year = DateTime.now().year;
  late Future<Map<String, dynamic>> future;

  @override
  void initState() {
    super.initState();
    future = load();
  }

  Future<Map<String, dynamic>> load() async {
    final results = await Future.wait([
      ReportService.myRecords(year),
      ReportService.myAssignments(year),
      SundayService.allClasses(),
    ]);
    return {
      'records': results[0],
      'assignments': results[1],
      'classes': results[2],
    };
  }

  void reload() {
    setState(() {
      future = load();
    });
  }

  List<DateTime> sundaysOf(int month) {
    final list = <DateTime>[];
    for (var day = 1; day <= 31; day++) {
      final d = DateTime(year, month, day);
      if (d.month != month) break;
      if (d.weekday == DateTime.sunday) list.add(d);
    }
    return list;
  }

  // taught = green, covered = gold, none = empty ring, future = faint
  Widget dot(String kind, {double size = 20}) {
    final Color fill;
    final Color border;
    if (kind == 'taught') {
      fill = AppColors.navy;
      border = AppColors.navy;
    } else if (kind == 'covered') {
      fill = AppColors.gold;
      border = AppColors.gold;
    } else if (kind == 'future') {
      fill = AppColors.field;
      border = AppColors.border;
    } else {
      fill = Colors.transparent;
      border = AppColors.navy.withValues(alpha: 0.35);
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: 2),
      ),
    );
  }

  Widget legendItem(String kind, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        dot(kind, size: 14),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 13)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My year')),
      body: FutureBuilder<Map<String, dynamic>>(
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
                  FilledButton(onPressed: reload, child: const Text('Retry')),
                ],
              ),
            );
          }

          final records = snapshot.data!['records'] as List<Map<String, dynamic>>;
          final assignments =
              snapshot.data!['assignments'] as List<Map<String, dynamic>>;
          final classes = snapshot.data!['classes'] as List<Map<String, dynamic>>;

          final classNames = <int, String>{
            for (final c in classes) c['id'] as int: c['name'] as String,
          };
          // month number -> the class I was assigned
          final myClass = <int, String>{
            for (final a in assignments)
              DateTime.parse(a['month'] as String).month:
                  classNames[a['class_id']] ?? '',
          };
          final recordFor = <String, Map<String, dynamic>>{
            for (final r in records) r['service_date'] as String: r,
          };

          final now = DateTime.now();
          final today = SundayService.dbDate(now);
          final taught = records.where((r) => r['is_substitute'] != true).length;
          final covered = records.where((r) => r['is_substitute'] == true).length;
          final inClass = taught + covered;

          String kindFor(DateTime sunday) {
            final ds = SundayService.dbDate(sunday);
            final rec = recordFor[ds];
            if (rec != null) {
              return rec['is_substitute'] == true ? 'covered' : 'taught';
            }
            return ds.compareTo(today) > 0 ? 'future' : 'none';
          }

          final thisMonth = myClass[now.month] ?? 'Not teaching';
          final nextMonth =
              now.month < 12 ? (myClass[now.month + 1] ?? 'Not set yet') : 'Next year';

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  HeroCard(
                    label: 'Your year, $year',
                    value: inClass == 1 ? '1 Sunday in class' : '$inClass Sundays in class',
                    captions: [
                      covered > 0
                          ? 'Including $covered covering for someone else'
                          : 'Thank you for serving the children 💚',
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: StatTile(label: 'This month', value: thisMonth),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatTile(label: 'Next month', value: nextMonth),
                      ),
                    ],
                  ),
                  sectionTitle('Your year at a glance'),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      legendItem('taught', 'You taught'),
                      legendItem('covered', 'You covered'),
                      legendItem('none', 'Nothing recorded'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          for (var m = 1; m <= 12; m++)
                            Builder(
                              builder: (context) {
                                final sundays = sundaysOf(m);
                                final assigned = myClass[m];
                                final hasRecord = sundays.any(
                                  (s) => recordFor.containsKey(SundayService.dbDate(s)),
                                );
                                final label = assigned ??
                                    (m <= now.month ? 'Not teaching' : 'Not set yet');
                                return Padding(
                                  padding: EdgeInsets.only(bottom: m == 12 ? 0 : 16),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        width: 44,
                                        child: Text(
                                          ReportService.monthNames[m - 1],
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              label,
                                              style: TextStyle(
                                                fontWeight: assigned != null
                                                    ? FontWeight.w600
                                                    : FontWeight.normal,
                                                color: assigned != null
                                                    ? AppColors.navy
                                                    : Colors.black45,
                                              ),
                                            ),
                                            if (assigned != null || hasRecord) ...[
                                              const SizedBox(height: 6),
                                              Wrap(
                                                spacing: 8,
                                                runSpacing: 6,
                                                children: [
                                                  for (final s in sundays)
                                                    dot(kindFor(s)),
                                                ],
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  )
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Months without a class give other teachers their turn.',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}