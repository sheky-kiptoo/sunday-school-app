import 'dart:async';

import 'package:flutter/material.dart';

import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/greeting_header.dart';
import 'overview_tab.dart';
import 'plan_tab.dart';
import 'profile_tab.dart';
import 'reports_tab.dart';
import 'teachers_tab.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  static const titles = ['Overview', 'Plan', 'Teachers', 'Reports', 'Profile'];
  int tab = 0;
  Map<String, dynamic>? profile;
  int openRequests = 0;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    loadProfile();
    loadRequests();
    // Checks for new "I can't make it" requests every 2 minutes
    timer = Timer.periodic(const Duration(minutes: 2), (_) => loadRequests());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> loadProfile() async {
    try {
      final p = await AuthService.fetchProfile();
      if (!mounted) return;
      setState(() => profile = p);
    } catch (_) {
      // The greeting just shows without a name if this fails
    }
  }

  Future<void> loadRequests() async {
    try {
      final n = await AdminService.openRequestCount();
      if (!mounted) return;
      setState(() => openRequests = n);
    } catch (_) {}
  }

  Widget teachersIcon(IconData icon) {
    return Badge(
      isLabelVisible: openRequests > 0,
      label: Text('$openRequests'),
      child: Icon(icon),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The Profile tab draws its own app bar
      appBar: tab == 4 ? null : AppBar(title: Text(titles[tab])),
      body: Column(
        children: [
          if (tab == 0)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: GreetingHeader(name: AuthService.firstName(profile)),
                  ),
                ),
              ),
            ),
          Expanded(
            child: IndexedStack(
              index: tab,
              children: [
                const OverviewTab(),
                const PlanTab(),
                TeachersTab(onRequestsChanged: loadRequests),
                const ReportsTab(),
                ProfileTab(profile: profile, onChanged: loadProfile),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) {
          setState(() => tab = i);
          loadRequests();
        },
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.navy.withValues(alpha: 0.15),
        elevation: 0,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Overview',
          ),
          const NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note),
            label: 'Plan',
          ),
          NavigationDestination(
            icon: teachersIcon(Icons.groups_outlined),
            selectedIcon: teachersIcon(Icons.groups),
            label: 'Teachers',
          ),
          const NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Reports',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
