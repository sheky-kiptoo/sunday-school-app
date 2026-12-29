import 'package:flutter/material.dart';

import '../services/report_service.dart';
import '../widgets/report_widgets.dart';

class OfferingsReport extends StatelessWidget {
  final int year;
  final List<Map<String, dynamic>> classes;
  final List<Map<String, dynamic>> rows;

  const OfferingsReport({
    super.key,
    required this.year,
    required this.classes,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    final classIds = [for (final c in classes) c['id'] as int];
    final names = [for (final c in classes) c['name'] as String];
    final shortNames = [
      for (final n in names) n.replaceFirst('Champions ', 'C'),
    ];

    // date -> class id -> amount
    final byDate = <String, Map<int, double>>{};
    for (final r in rows) {
      final date = r['service_date'] as String;
      final id = r['class_id'] as int;
      final amount = (r['amount'] as num).toDouble();
      final m = byDate.putIfAbsent(date, () => <int, double>{});
      m[id] = (m[id] ?? 0) + amount;
    }
    final dates = byDate.keys.toList()..sort();

    if (dates.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No offerings recorded in $year yet.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    double dayTotal(String date) =>
        byDate[date]!.values.fold<double>(0, (a, b) => a + b);

    // Whole-year total for each class
    final classTotal = <double>[];
    for (final id in classIds) {
      var sum = 0.0;
      for (final date in dates) {
        sum += byDate[date]![id] ?? 0;
      }
      classTotal.add(sum);
    }
    final grandTotal = classTotal.fold<double>(0, (a, b) => a + b);

    // Best Sunday
    var bestDate = dates.first;
    var bestAmount = 0.0;
    for (final date in dates) {
      final t = dayTotal(date);
      if (t > bestAmount) {
        bestAmount = t;
        bestDate = date;
      }
    }

    // Month rows
    final monthRows = <MonthRowData>[];
    final monthTable = <List<String>>[];
    for (var m = 1; m <= 12; m++) {
      final inMonth = [
        for (final date in dates)
          if (DateTime.parse(date).month == m) date,
      ];
      if (inMonth.isEmpty) continue;
      final parts = <double>[];
      for (final id in classIds) {
        var sum = 0.0;
        for (final date in inMonth) {
          sum += byDate[date]![id] ?? 0;
        }
        parts.add(sum);
      }
      final total = parts.fold<double>(0, (a, b) => a + b);
      monthRows.add(
        MonthRowData(
          label: ReportService.monthNames[m - 1],
          parts: parts,
          text: ReportService.number(total),
        ),
      );
      monthTable.add([
        ReportService.monthNames[m - 1],
        for (final v in parts) ReportService.number(v),
        ReportService.number(total),
      ]);
    }

    String cell(double? v) => v == null ? '-' : ReportService.number(v);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            HeroCard(
              label: 'Offering collected in $year',
              value: 'KSh ${ReportService.number(grandTotal)}',
              captions: [
                'About KSh ${ReportService.number((grandTotal / dates.length).round())} each Sunday',
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: StatTile(
                    label:
                        'Best Sunday • ${ReportService.shortDate(DateTime.parse(bestDate))}',
                    value: 'KSh ${ReportService.number(bestAmount)}',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatTile(
                    label: 'Sundays recorded',
                    value: '${dates.length}',
                  ),
                ),
              ],
            ),
            sectionTitle('Which class gave the most?'),
            ClassBars(
              names: names,
              values: classTotal,
              format: (v) => 'KSh ${ReportService.number(v)}',
            ),
            sectionTitle('Each month (KSh)'),
            ChartLegend(
              labels: names,
              colors: [for (var i = 0; i < names.length; i++) colorForIndex(i)],
            ),
            const SizedBox(height: 10),
            MonthRows(rows: monthRows),
            const SizedBox(height: 12),
            DetailsTable(
              title: 'Show the numbers by month',
              headers: ['Month', ...shortNames, 'Total'],
              rows: monthTable,
            ),
            DetailsTable(
              title: 'Show the numbers by Sunday',
              headers: ['Sunday', ...shortNames, 'Total'],
              rows: [
                for (final date in dates.reversed)
                  [
                    ReportService.shortDate(DateTime.parse(date)),
                    for (final id in classIds) cell(byDate[date]![id]),
                    ReportService.number(dayTotal(date)),
                  ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
