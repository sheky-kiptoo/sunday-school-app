import 'package:flutter/material.dart';

import '../services/admin_service.dart';
import '../services/report_service.dart';
import '../theme.dart';
import '../widgets/report_widgets.dart';
import 'attendance_report.dart';
import 'offerings_report.dart';
import 'teachers_report.dart';

class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key});

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  late int year;
  late Future<Map<String, dynamic>> future;

  @override
  void initState() {
    super.initState();
    year = DateTime.now().year;
    future = load();
  }

  // Future.wait sends all six requests at the same time
  Future<Map<String, dynamic>> load() async {
    final results = await Future.wait([
      AdminService.classesWithAges(),
      ReportService.attendance(year),
      ReportService.offerings(year),
      ReportService.teacherRecords(year),
      ReportService.assignments(year),
      AdminService.nameMap(),
    ]);
    return {
      'classes': results[0],
      'attendance': results[1],
      'offerings': results[2],
      'records': results[3],
      'assignments': results[4],
      'names': results[5],
    };
  }

  void reload() {
    setState(() {
      future = load();
    });
  }

  void changeYear(int y) {
    setState(() {
      year = y;
      future = load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          YearSelector(year: year, onChanged: changeYear, onRefresh: reload),
          const TabBar(
            labelColor: AppColors.navy,
            indicatorColor: AppColors.navy,
            tabs: [
              Tab(text: 'Attendance'),
              Tab(text: 'Offerings'),
              Tab(text: 'Teachers'),
            ],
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

                final data = snapshot.data!;
                final classes = data['classes'] as List<Map<String, dynamic>>;
                final attendance =
                    data['attendance'] as List<Map<String, dynamic>>;

                return TabBarView(
                  children: [
                    AttendanceReport(
                      year: year,
                      classes: classes,
                      rows: attendance,
                    ),
                    OfferingsReport(
                      year: year,
                      classes: classes,
                      rows: data['offerings'] as List<Map<String, dynamic>>,
                    ),
                    TeachersReport(
                      year: year,
                      classes: classes,
                      records: data['records'] as List<Map<String, dynamic>>,
                      attendance: attendance,
                      assignments:
                          data['assignments'] as List<Map<String, dynamic>>,
                      names: data['names'] as Map<String, String>,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
