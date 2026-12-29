import 'package:flutter/material.dart';

import '../theme.dart';
import 'people_tab.dart';
import 'requests_tab.dart';
import 'roster_tab.dart';

class TeachersTab extends StatefulWidget {
  final VoidCallback onRequestsChanged;

  const TeachersTab({super.key, required this.onRequestsChanged});

  @override
  State<TeachersTab> createState() => _TeachersTabState();
}

class _TeachersTabState extends State<TeachersTab> {
  // Bumped when someone is added, so the roster dropdowns refresh
  int peopleVersion = 0;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const TabBar(
            labelColor: AppColors.navy,
            indicatorColor: AppColors.navy,
            tabs: [
              Tab(text: 'Requests'),
              Tab(text: 'Roster'),
              Tab(text: 'People'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                RequestsTab(onChanged: widget.onRequestsChanged),
                RosterTab(key: ValueKey('roster-$peopleVersion')),
                PeopleTab(onChanged: () => setState(() => peopleVersion++)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
