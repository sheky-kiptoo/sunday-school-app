import 'package:flutter/material.dart';

import '../services/admin_service.dart';
import '../services/sunday_service.dart';
import '../theme.dart';
import '../widgets/visitors_entry_card.dart';

class OverviewTab extends StatefulWidget {
  const OverviewTab({super.key});

  @override
  State<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<OverviewTab> {
  late DateTime sunday;
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    sunday = AdminService.latestSunday();
    future = AdminService.overview(sunday);
  }

  void loadFor(DateTime date) {
    setState(() {
      sunday = date;
      future = AdminService.overview(date);
    });
  }

  DateTime weekFrom(int weeks) =>
      DateTime(sunday.year, sunday.month, sunday.day + weeks * 7);

  Widget teacherLine(Map<String, dynamic> t) {
    final substitute = t['substitute'] as bool;
    final covering = t['coveredFor'] as String?;
    final text = substitute
        ? '${t['name']} (substitute${covering != null ? ', covering $covering' : ''})'
        : '${t['name']} taught';
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(
            substitute ? Icons.swap_horiz : Icons.check_circle_outline,
            size: 18,
            color: AppColors.navy,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              t['submittedText'] == null
                  ? text
                  : '$text • ${t['submittedText']}',
            ),
          ),
          if (t['submittedSlot'] != null && t['submittedSlot'] != 'during')
            Icon(
              Icons.warning_amber_rounded,
              size: 18,
              color: Colors.orange.shade800,
            ),
        ],
      ),
    );
  }

  Widget timingRow(String text, String slot) {
    const labels = {
      'during': 'During class',
      'before': 'Before class',
      'after': 'After class',
      'edited': 'Edited after class',
    };
    final ok = slot == 'during';
    final color = ok ? AppColors.navy : Colors.orange.shade800;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(
            ok ? Icons.schedule : Icons.warning_amber_rounded,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '$text • ${labels[slot]}',
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget classCard(Map<String, dynamic> c) {
    final present = c['present'] as int;
    final absent = c['absent'] as int;
    final visitors = c['visitors'] as int;
    final hasOffering = c['hasOffering'] as bool;
    final teachers = c['teachers'] as List<Map<String, dynamic>>;

    final registerText = present + absent == 0
        ? 'Register not taken yet'
        : 'Present $present  •  Absent $absent'
              '${visitors > 0 ? '  •  $visitors visitor(s)' : ''}';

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
            const SizedBox(height: 8),
            Text(registerText),
            const SizedBox(height: 3),
            Text(
              hasOffering
                  ? 'Offering: ${AdminService.money(c['offering'] as double)}'
                  : 'Offering not entered yet',
            ),
            if (c['registerText'] != null)
              timingRow(
                c['registerText'] as String,
                c['registerSlot'] as String,
              ),
            const SizedBox(height: 6),
            if (teachers.isEmpty)
              const Text(
                'No teacher has submitted yet',
                style: TextStyle(color: Colors.black54),
              )
            else
              for (final t in teachers) teacherLine(t),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final atLatest = !sunday.isBefore(SundayService.thisSunday());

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
                    tooltip: 'Previous Sunday',
                    onPressed: () => loadFor(weekFrom(-1)),
                  ),
                  Expanded(
                    child: Text(
                      SundayService.prettyDate(sunday),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    tooltip: 'Next Sunday',
                    onPressed: atLatest ? null : () => loadFor(weekFrom(1)),
                  ),
                ],
              ),
            ),
            Expanded(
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
                            onPressed: () => loadFor(sunday),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }

                  final classes = snapshot.data!;
                  var totalPresent = 0;
                  double totalOffering = 0;
                  for (final c in classes) {
                    totalPresent += c['present'] as int;
                    totalOffering += c['offering'] as double;
                  }

                  return RefreshIndicator(
                    onRefresh: () async => loadFor(sunday),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.navy,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Children present',
                                      style: TextStyle(
                                        color: AppColors.background.withValues(
                                          alpha: 0.75,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '$totalPresent',
                                      style: const TextStyle(
                                        color: AppColors.background,
                                        fontSize: 30,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Total offering',
                                      style: TextStyle(
                                        color: AppColors.background.withValues(
                                          alpha: 0.75,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      AdminService.money(totalOffering),
                                      style: const TextStyle(
                                        color: AppColors.background,
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        const VisitorsEntryCard(),
                        for (final c in classes) classCard(c),
                      ],
                    ),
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
