import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/kids_service.dart';
import '../theme.dart';
import '../widgets/event_widgets.dart';
import 'kids_class_screen.dart';

class KidsHome extends StatefulWidget {
  const KidsHome({super.key});

  @override
  State<KidsHome> createState() => _KidsHomeState();
}

class _KidsHomeState extends State<KidsHome> {
  late Future<List<Map<String, dynamic>>> events;

  @override
  void initState() {
    super.initState();
    events = KidsService.events();
  }

  Widget ageCard(KidsGroup g) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Get.to(() => KidsClassScreen(group: g)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
                            Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: g.color.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Text(g.emoji, style: const TextStyle(fontSize: 34)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      g.ages,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy,
                      ),
                    ),
                    Text(g.name, style: const TextStyle(fontSize: 15)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Children's corner")),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Hello friend! 👋',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 6),
              const Text('How old are you?', style: TextStyle(fontSize: 20)),
              const SizedBox(height: 18),
              for (final g in KidsService.groups) ageCard(g),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: events,
                builder: (context, snapshot) {
                  final list = snapshot.data;
                  if (list == null || list.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: UpcomingEventsCard(events: list),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
