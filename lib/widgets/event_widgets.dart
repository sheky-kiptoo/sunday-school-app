import 'package:flutter/material.dart';

import '../services/report_service.dart';
import '../theme.dart';

// The little green "DEC / 25" square
class DateTile extends StatelessWidget {
  final DateTime date;

  const DateTile({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            ReportService.monthNames[date.month - 1].toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 1,
              color: AppColors.background.withValues(alpha: 0.8),
            ),
          ),
          Text(
            '${date.day}',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.background,
            ),
          ),
        ],
      ),
    );
  }
}

// "9:00 AM • Main hall", leaving out whatever is empty
String eventDetails(Map<String, dynamic> e) {
  final parts = <String>[];
  final time = ((e['event_time'] as String?) ?? '').trim();
  final place = ((e['location'] as String?) ?? '').trim();
  if (time.isNotEmpty) parts.add(time);
  if (place.isNotEmpty) parts.add(place);
  return parts.join(' • ');
}

// The "Coming up" card on a teacher's Home screen
class UpcomingEventsCard extends StatelessWidget {
  final List<Map<String, dynamic>> events;

  const UpcomingEventsCard({super.key, required this.events});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Coming up',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 12),
            if (events.isEmpty)
              const Text(
                'No events coming up yet. Approved events will show here.',
                style: TextStyle(color: Colors.black54),
              ),
            for (var i = 0; i < events.length; i++)
              Padding(
                padding: EdgeInsets.only(
                  bottom: i == events.length - 1 ? 0 : 14,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DateTile(
                      date: DateTime.parse(events[i]['event_date'] as String),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            events[i]['title'] as String,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (eventDetails(events[i]).isNotEmpty)
                            Text(eventDetails(events[i])),
                          if (((events[i]['description'] as String?) ?? '')
                              .trim()
                              .isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                events[i]['description'] as String,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.black54),
                              ),
                            ),
                          if (events[i]['audience'] == 'teachers')
                            const Padding(
                              padding: EdgeInsets.only(top: 4),
                              child: Text(
                                'Teachers only',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.gold,
                                ),
                              ),
                            ),
                        ],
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
