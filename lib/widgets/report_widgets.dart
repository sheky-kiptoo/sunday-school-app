import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

// One colour per class: forest green, muted gold, clay red
const classColors = [Color(0xFF2F5D46), Color(0xFFB38B2D), Color(0xFF9C4A3A)];

Color colorForIndex(int i) => classColors[i % classColors.length];

Widget sectionTitle(String text) {
  return Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 10),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.navy,
      ),
    ),
  );
}

// The big green card at the top of a report: one headline you read at a glance
class HeroCard extends StatelessWidget {
  final String label;
  final String value;
  final List<String> captions;

  const HeroCard({
    super.key,
    required this.label,
    required this.value,
    this.captions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final soft = AppColors.background.withValues(alpha: 0.8);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: soft, fontSize: 15)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.background,
                fontSize: 36,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          for (final c in captions)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(c, style: TextStyle(color: soft, fontSize: 15)),
            ),
        ],
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  final String label;
  final String value;

  const StatTile({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navy,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// A rounded progress bar drawn from plain boxes (no axes, no grid)
class SoftBar extends StatelessWidget {
  final double fraction; // 0.0 to 1.0
  final Color color;
  final double height;

  const SoftBar({
    super.key,
    required this.fraction,
    required this.color,
    this.height = 14,
  });

  @override
  Widget build(BuildContext context) {
    final f = fraction.isNaN ? 0.0 : fraction.clamp(0.0, 1.0).toDouble();
    return LayoutBuilder(
      builder: (context, c) {
        final filled = f == 0 ? 0.0 : math.max(c.maxWidth * f, height);
        return Stack(
          children: [
            Container(
              height: height,
              decoration: BoxDecoration(
                color: AppColors.field,
                borderRadius: BorderRadius.circular(height / 2),
              ),
            ),
            Container(
              height: height,
              width: filled,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(height / 2),
              ),
            ),
          ],
        );
      },
    );
  }
}

// One labelled bar per class, with the number written next to the name.
// A null value means "no register that day".
class ClassBars extends StatelessWidget {
  final List<String> names;
  final List<double?> values;
  final String Function(double) format;

  const ClassBars({
    super.key,
    required this.names,
    required this.values,
    required this.format,
  });

  @override
  Widget build(BuildContext context) {
    var maxValue = 0.0;
    for (final v in values) {
      if (v != null && v > maxValue) maxValue = v;
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (var i = 0; i < names.length; i++)
              Padding(
                padding: EdgeInsets.only(
                  bottom: i == names.length - 1 ? 0 : 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            names[i],
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          values[i] == null
                              ? 'No register'
                              : format(values[i]!),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: values[i] == null
                                ? Colors.black45
                                : AppColors.navy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SoftBar(
                      fraction: (values[i] == null || maxValue == 0)
                          ? 0
                          : values[i]! / maxValue,
                      color: colorForIndex(i),
                      height: 16,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Upright bars with the number on top and the date underneath. Tap to select.
class WeekBars extends StatelessWidget {
  final List<int> values;
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  const WeekBars({
    super.key,
    required this.values,
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    var maxValue = 1;
    for (final v in values) {
      if (v > maxValue) maxValue = v;
    }
    const barArea = 120.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < values.length; i++)
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 64),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => onSelect(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 3,
                        vertical: 4,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${values[i]}',
                            style: TextStyle(
                              fontSize: i == selected ? 16 : 13,
                              fontWeight: FontWeight.bold,
                              color: i == selected
                                  ? AppColors.navy
                                  : Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: double.infinity,
                            height: math.max(
                              6.0,
                              barArea * values[i] / maxValue,
                            ),
                            decoration: BoxDecoration(
                              color: i == selected
                                  ? AppColors.navy
                                  : AppColors.navy.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            labels[i],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              height: 1.2,
                              fontWeight: i == selected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// One bar split into coloured pieces, one piece per class
class StackedBar extends StatelessWidget {
  final List<double> values;
  final double height;

  const StackedBar({super.key, required this.values, this.height = 18});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: Container(
        height: height,
        color: AppColors.field,
        child: Row(
          children: [
            for (var i = 0; i < values.length; i++)
              if (values[i] > 0)
                Expanded(
                  flex: math.max(1, (values[i] * 100).round()),
                  child: Container(color: colorForIndex(i)),
                ),
          ],
        ),
      ),
    );
  }
}

class MonthRowData {
  final String label;
  final List<double> parts; // one number per class
  final String text; // what is written at the end of the row

  const MonthRowData({
    required this.label,
    required this.parts,
    required this.text,
  });
}

// A list of months, each with a coloured bar and the number at the end
class MonthRows extends StatelessWidget {
  final List<MonthRowData> rows;

  const MonthRows({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    var maxTotal = 0.0;
    for (final r in rows) {
      final t = r.parts.fold<double>(0, (a, b) => a + b);
      if (t > maxTotal) maxTotal = t;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++)
              Padding(
                padding: EdgeInsets.only(bottom: i == rows.length - 1 ? 0 : 14),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      child: Text(
                        rows[i].label,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final total = rows[i].parts.fold<double>(
                            0,
                            (a, b) => a + b,
                          );
                          final f = maxTotal == 0 ? 0.0 : total / maxTotal;
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: math.max(c.maxWidth * f, 14.0),
                              child: StackedBar(values: rows[i].parts),
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(
                      width: 72,
                      child: Text(
                        rows[i].text,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ChartLegend extends StatelessWidget {
  final List<String> labels;
  final List<Color> colors;

  const ChartLegend({super.key, required this.labels, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 6,
      children: [
        for (var i = 0; i < labels.length; i++)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: colors[i],
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(labels[i]),
            ],
          ),
      ],
    );
  }
}

class ReportTable extends StatelessWidget {
  final List<String> headers;
  final List<List<String>> rows;

  const ReportTable({super.key, required this.headers, required this.rows});

  Widget line(List<String> cells, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: Row(
        children: [
          for (var i = 0; i < cells.length; i++)
            Expanded(
              flex: i == 0 ? 2 : 1,
              child: Text(
                cells[i],
                textAlign: i == 0 ? TextAlign.left : TextAlign.right,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        line(headers, bold: true),
        const Divider(height: 1),
        for (final r in rows) line(r),
        const SizedBox(height: 8),
      ],
    );
  }
}

// The exact numbers, hidden until someone taps to open them
class DetailsTable extends StatelessWidget {
  final String title;
  final List<String> headers;
  final List<List<String>> rows;

  const DetailsTable({
    super.key,
    required this.title,
    required this.headers,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        children: [ReportTable(headers: headers, rows: rows)],
      ),
    );
  }
}

class YearSelector extends StatelessWidget {
  final int year;
  final ValueChanged<int> onChanged;
  final VoidCallback onRefresh;

  const YearSelector({
    super.key,
    required this.year,
    required this.onChanged,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          tooltip: 'Previous year',
          onPressed: year > 2024 ? () => onChanged(year - 1) : null,
        ),
        Text(
          '$year',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          tooltip: 'Next year',
          onPressed: year < DateTime.now().year
              ? () => onChanged(year + 1)
              : null,
        ),
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh',
          onPressed: onRefresh,
        ),
      ],
    );
  }
}
