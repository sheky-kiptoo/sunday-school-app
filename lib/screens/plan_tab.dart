import 'package:flutter/material.dart';

import '../theme.dart';
import 'events_tab.dart';
import 'lessons_tab.dart';

class PlanTab extends StatelessWidget {
  const PlanTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            labelColor: AppColors.navy,
            indicatorColor: AppColors.navy,
            tabs: [
              Tab(text: 'Lessons'),
              Tab(text: 'Events'),
            ],
          ),
          Expanded(child: TabBarView(children: [LessonsTab(), EventsTab()])),
        ],
      ),
    );
  }
}
