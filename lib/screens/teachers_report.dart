import 'package:flutter/material.dart';

import '../services/report_service.dart';
import '../services/sunday_service.dart';
import '../theme.dart';
import '../widgets/report_widgets.dart';

class TeachersReport extends StatelessWidget {
  final int year;
  final List<Map<String, dynamic>> classes;
  final List<Map<String, dynamic>> records;
  final List<Map<String, dynamic>> attendance;
  final List<Map<String, dynamic>> assignments;
  final Map<String, String> names;

  const TeachersReport({
    super.key,
    required this.year,
    required this.classes,
    required this.records,
    required this.attendance,
    required this.assignments,
    required this.names,
  });

  Color colorOf(String status) {
    if (status == 'taught') return AppColors.navy;
    if (status == 'covered') return AppColors.gold;
    return Colors.red.shade700;
  }

  Widget dot(String status) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(color: colorOf(status), shape: BoxShape.circle),
    );
  }

  Widget entryTile(Map<String, dynamic> e, Map<int, String> classNames) {
    final status = e['status'] as String;
    final label = status == 'taught'
        ? 'Taught'
        : status == 'covered'
        ? 'Covered'
        : 'Missed';
    final date = ReportService.shortDate(DateTime.parse(e['date'] as String));
    return ListTile(
      dense: true,
      leading: dot(status),
      title: Text('$date • ${classNames[e['classId']] ?? ''}'),
      trailing: Text(
        label,
        style: TextStyle(color: colorOf(status), fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget teacherCard(Map<String, dynamic> p, Map<int, String> classNames) {
    final taught = p['taught'] as int;
    final missed = p['missed'] as int;
    final covered = p['covered'] as int;
    final entries = (p['entries'] as List).cast<Map<String, dynamic>>();
    final summary = [
      'Taught $taught',
      if (covered > 0) 'Covered $covered',
      if (missed > 0) 'Missed $missed',
    ].join('  •  ');

    return Card(
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(
          p['name'] as String,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 5,
                runSpacing: 5,
                children: [for (final e in entries) dot(e['status'] as String)],
              ),
              const SizedBox(height: 8),
              Text(summary),
            ],
          ),
        ),
        children: [for (final e in entries.reversed) entryTile(e, classNames)],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = SundayService.dbDate(DateTime.now());
    final classNames = <int, String>{
      for (final c in classes) c['id'] as int: c['name'] as String,
    };

    // Sundays when church was held: someone submitted a register or their day
    final heldSet = <String>{
      for (final r in records) r['service_date'] as String,
      for (final r in attendance) r['service_date'] as String,
    }..removeWhere((d) => d.compareTo(today) > 0);
    final held = heldSet.toList()..sort();

    if (held.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No Sundays recorded in $year yet.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    // "teacher|date" -> that teacher's record
    final recordFor = <String, Map<String, dynamic>>{
      for (final r in records) '${r['teacher_id']}|${r['service_date']}': r,
    };
    // "teacher|2026-12" -> the class they were assigned that month
    final assignedClass = <String, int>{
      for (final a in assignments)
        '${a['teacher_id']}|${(a['month'] as String).substring(0, 7)}':
            a['class_id'] as int,
    };
    final teacherIds = <String>{
      for (final a in assignments) a['teacher_id'] as String,
      for (final r in records) r['teacher_id'] as String,
    };

    final people = <Map<String, dynamic>>[];
    for (final t in teacherIds) {
      final entries = <Map<String, dynamic>>[];
      var taught = 0;
      var missed = 0;
      var covered = 0;

      for (final date in held) {
        final rec = recordFor['$t|$date'];
        final assigned = assignedClass['$t|${date.substring(0, 7)}'];
        if (rec != null) {
          final isSub = rec['is_substitute'] == true;
          if (isSub) {
            covered++;
          } else {
            taught++;
          }
          entries.add({
            'date': date,
            'status': isSub ? 'covered' : 'taught',
            'classId': rec['class_id'],
          });
        } else if (assigned != null) {
          missed++;
          entries.add({'date': date, 'status': 'missed', 'classId': assigned});
        }
      }

      if (entries.isEmpty) continue;
      people.add({
        'name': names[t] ?? 'Unknown teacher',
        'taught': taught,
        'missed': missed,
        'covered': covered,
        'entries': entries,
      });
    }
    people.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Each dot is one Sunday • ${held.length} held in $year',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    ChartLegend(
                      labels: const ['Taught', 'Covered for someone', 'Missed'],
                      colors: [
                        AppColors.navy,
                        AppColors.gold,
                        Colors.red.shade700,
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      '"Missed" means an assigned teacher did not submit that '
                      'Sunday, so it may just be a forgotten submit. '
                      'Tap a name to see the details.',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
            for (final p in people) teacherCard(p, classNames),
          ],
        ),
      ),
    );
  }
}
