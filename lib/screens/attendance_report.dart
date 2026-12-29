import 'package:flutter/material.dart';

import '../services/report_service.dart';
import '../services/sunday_service.dart';
import '../widgets/report_widgets.dart';

const _fullMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

// Everything the three views need, worked out once
class _Data {
  final List<String> dates; // Sundays with a register, oldest first
  final Map<String, Map<int, int>> present; // date -> class id -> present
  final Map<String, int> visitorsOn; // date -> visitors who came
  final Map<int, int> visits; // class id -> visitor visits in the year
  final List<int> classIds;
  final List<String> names;
  final List<String> shortNames;

  _Data({
    required this.dates,
    required this.present,
    required this.visitorsOn,
    required this.visits,
    required this.classIds,
    required this.names,
    required this.shortNames,
  });

  int totalOn(String date) =>
      present[date]!.values.fold<int>(0, (a, b) => a + b);
}

class AttendanceReport extends StatefulWidget {
  final int year;
  final List<Map<String, dynamic>> classes;
  final List<Map<String, dynamic>> rows;

  const AttendanceReport({
    super.key,
    required this.year,
    required this.classes,
    required this.rows,
  });

  @override
  State<AttendanceReport> createState() => _AttendanceReportState();
}

class _AttendanceReportState extends State<AttendanceReport> {
  int view = 0; // 0 = Sundays, 1 = Months, 2 = Year
  String? pickedDate; // the Sunday chosen by tapping a bar

  String dayMonth(String date) {
    final d = DateTime.parse(date);
    return '${d.day}\n${ReportService.monthNames[d.month - 1]}';
  }

  List<Widget> sundaysView(_Data d) {
    final recent = d.dates.length > 8
        ? d.dates.sublist(d.dates.length - 8)
        : d.dates;
    final sel = (pickedDate != null && recent.contains(pickedDate))
        ? pickedDate!
        : recent.last;
    final at = d.dates.indexOf(sel);
    final total = d.totalOn(sel);

    final String compare;
    if (at == 0) {
      compare = 'The first Sunday recorded';
    } else {
      final diff = total - d.totalOn(d.dates[at - 1]);
      compare = diff > 0
          ? '$diff more than the Sunday before'
          : diff < 0
          ? '${-diff} fewer than the Sunday before'
          : 'The same as the Sunday before';
    }
    final visitors = d.visitorsOn[sel] ?? 0;

    return [
      const SizedBox(height: 16),
      HeroCard(
        label: SundayService.prettyDate(DateTime.parse(sel)),
        value: total == 1 ? '1 child' : '$total children',
        captions: [
          compare,
          if (visitors > 0)
            (visitors == 1
                ? '1 visitor among them'
                : '$visitors visitors among them'),
        ],
      ),
      sectionTitle('Which class had the most?'),
      ClassBars(
        names: d.names,
        values: [for (final id in d.classIds) d.present[sel]![id]?.toDouble()],
        format: (v) => '${v.round()}',
      ),
      sectionTitle('The last ${recent.length} Sundays'),
      const Text(
        'Tap a bar to look at that Sunday.',
        style: TextStyle(fontSize: 12, color: Colors.black54),
      ),
      const SizedBox(height: 8),
      WeekBars(
        values: [for (final date in recent) d.totalOn(date)],
        labels: [for (final date in recent) dayMonth(date)],
        selected: recent.indexOf(sel),
        onSelect: (i) => setState(() => pickedDate = recent[i]),
      ),
      const SizedBox(height: 12),
      DetailsTable(
        title: 'Show the numbers',
        headers: ['Sunday', ...d.shortNames, 'Total'],
        rows: [
          for (final date in d.dates.reversed)
            [
              ReportService.shortDate(DateTime.parse(date)),
              for (final id in d.classIds)
                d.present[date]!.containsKey(id)
                    ? '${d.present[date]![id]}'
                    : '-',
              '${d.totalOn(date)}',
            ],
        ],
      ),
    ];
  }

  List<Widget> monthsView(_Data d) {
    final rows = <MonthRowData>[];
    final tableRows = <List<String>>[];
    var bestMonth = 1;
    var bestAvg = -1.0;

    for (var m = 1; m <= 12; m++) {
      final inMonth = [
        for (final date in d.dates)
          if (DateTime.parse(date).month == m) date,
      ];
      if (inMonth.isEmpty) continue;

      final parts = <double>[];
      for (final id in d.classIds) {
        var sum = 0;
        var count = 0;
        for (final date in inMonth) {
          final v = d.present[date]![id];
          if (v != null) {
            sum += v;
            count++;
          }
        }
        parts.add(count == 0 ? 0.0 : sum / count);
      }
      final avgTotal =
          inMonth.fold<int>(0, (a, date) => a + d.totalOn(date)) /
          inMonth.length;

      rows.add(
        MonthRowData(
          label: ReportService.monthNames[m - 1],
          parts: parts,
          text: '${avgTotal.round()}',
        ),
      );
      tableRows.add([
        '${ReportService.monthNames[m - 1]} (${inMonth.length})',
        for (final v in parts) v.toStringAsFixed(1),
        avgTotal.toStringAsFixed(1),
      ]);
      if (avgTotal > bestAvg) {
        bestAvg = avgTotal;
        bestMonth = m;
      }
    }

    return [
      const SizedBox(height: 16),
      HeroCard(
        label: 'Busiest month',
        value: _fullMonths[bestMonth - 1],
        captions: ['About ${bestAvg.round()} children each Sunday'],
      ),
      sectionTitle('Children on an average Sunday'),
      ChartLegend(
        labels: d.names,
        colors: [for (var i = 0; i < d.names.length; i++) colorForIndex(i)],
      ),
      const SizedBox(height: 10),
      MonthRows(rows: rows),
      const SizedBox(height: 12),
      DetailsTable(
        title: 'Show the numbers',
        headers: ['Month (Sundays)', ...d.shortNames, 'Total'],
        rows: tableRows,
      ),
    ];
  }

  List<Widget> yearView(_Data d) {
    final avgs = <double>[];
    final bests = <int>[];
    for (final id in d.classIds) {
      var sum = 0;
      var count = 0;
      var best = 0;
      for (final date in d.dates) {
        final v = d.present[date]![id];
        if (v == null) continue;
        sum += v;
        count++;
        if (v > best) best = v;
      }
      avgs.add(count == 0 ? 0.0 : sum / count);
      bests.add(best);
    }

    var totalSum = 0;
    var bestTotal = 0;
    var bestDate = d.dates.first;
    for (final date in d.dates) {
      final t = d.totalOn(date);
      totalSum += t;
      if (t > bestTotal) {
        bestTotal = t;
        bestDate = date;
      }
    }
    final totalAvg = totalSum / d.dates.length;
    final visitTotal = d.visits.values.fold<int>(0, (a, b) => a + b);

    return [
      const SizedBox(height: 16),
      HeroCard(
        label: 'On an average Sunday in ${widget.year}',
        value: '${totalAvg.round()} children',
        captions: ['${d.dates.length} Sundays recorded'],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: StatTile(
              label:
                  'Best Sunday • ${ReportService.shortDate(DateTime.parse(bestDate))}',
              value: '$bestTotal children',
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StatTile(label: 'Visitor visits', value: '$visitTotal'),
          ),
        ],
      ),
      sectionTitle('Which class is the biggest?'),
      ClassBars(
        names: d.names,
        values: avgs,
        format: (v) => '${v.round()} on average',
      ),
      const SizedBox(height: 12),
      DetailsTable(
        title: 'Show the numbers',
        headers: const ['Class', 'Average', 'Best', 'Visitors'],
        rows: [
          for (var i = 0; i < d.classIds.length; i++)
            [
              d.names[i],
              avgs[i].toStringAsFixed(1),
              '${bests[i]}',
              '${d.visits[d.classIds[i]] ?? 0}',
            ],
          [
            'All classes',
            totalAvg.toStringAsFixed(1),
            '$bestTotal',
            '$visitTotal',
          ],
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final classIds = [for (final c in widget.classes) c['id'] as int];
    final names = [for (final c in widget.classes) c['name'] as String];
    final shortNames = [
      for (final n in names) n.replaceFirst('Champions ', 'C'),
    ];

    final present = <String, Map<int, int>>{};
    final visitorsOn = <String, int>{};
    final visits = <int, int>{};
    for (final r in widget.rows) {
      final date = r['service_date'] as String;
      final id = r['class_id'] as int;
      final byClass = present.putIfAbsent(date, () => <int, int>{});
      byClass[id] = (r['present'] as num).toInt();
      final v = (r['visitors'] as num).toInt();
      visitorsOn[date] = (visitorsOn[date] ?? 0) + v;
      visits[id] = (visits[id] ?? 0) + v;
    }
    final dates = present.keys.toList()..sort();

    if (dates.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No attendance recorded in ${widget.year} yet.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final d = _Data(
      dates: dates,
      present: present,
      visitorsOn: visitorsOn,
      visits: visits,
      classIds: classIds,
      names: names,
      shortNames: shortNames,
    );

    final List<Widget> content;
    if (view == 0) {
      content = sundaysView(d);
    } else if (view == 1) {
      content = monthsView(d);
    } else {
      content = yearView(d);
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment<int>(value: 0, label: Text('Sundays')),
                ButtonSegment<int>(value: 1, label: Text('Months')),
                ButtonSegment<int>(value: 2, label: Text('Year')),
              ],
              selected: {view},
              onSelectionChanged: (s) => setState(() => view = s.first),
            ),
            ...content,
          ],
        ),
      ),
    );
  }
}
