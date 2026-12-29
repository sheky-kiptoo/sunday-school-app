import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../screens/visitors_screen.dart';
import '../services/visitor_service.dart';
import '../theme.dart';

class VisitorsEntryCard extends StatefulWidget {
  const VisitorsEntryCard({super.key});

  @override
  State<VisitorsEntryCard> createState() => _VisitorsEntryCardState();
}

class _VisitorsEntryCardState extends State<VisitorsEntryCard> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    future = VisitorService.visitors();
  }

  String summary(List<Map<String, dynamic>> visitors) {
    int count(List<String> statuses) =>
        visitors.where((v) => statuses.contains(v['status'])).length;
    final fresh = count(['new', 'none']);
    final ready = count(['ready']);
    final follow = count(['stopped', 'lapsed']);
    final parts = [
      if (fresh > 0) '$fresh new',
      if (ready > 0) '$ready ready to join',
      if (follow > 0) '$follow to follow up',
    ];
    return parts.isEmpty
        ? 'No visitors to follow up right now'
        : 'Right now: ${parts.join(' • ')}';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: future,
        builder: (context, snapshot) {
          final text = snapshot.hasData
              ? summary(snapshot.data!)
              : 'Visitors, follow-up and your list of children';
          return ListTile(
            leading: const Icon(
              Icons.diversity_3_outlined,
              color: AppColors.navy,
            ),
            title: const Text(
              'Children & visitors',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(text),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await Get.to(() => const VisitorsScreen());
              if (!mounted) return;
              setState(() => future = VisitorService.visitors());
            },
          );
        },
      ),
    );
  }
}
