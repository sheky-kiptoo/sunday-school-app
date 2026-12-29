import 'package:flutter/material.dart';

import '../theme.dart';

class GreetingHeader extends StatelessWidget {
  final String? name; // first name, or null if not set yet

  const GreetingHeader({super.key, this.name});

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final String greeting;
    final String emoji;
    if (hour < 12) {
      greeting = 'Good morning';
      emoji = '☀️';
    } else if (hour < 17) {
      greeting = 'Good afternoon';
      emoji = '🌤️';
    } else {
      greeting = 'Good evening';
      emoji = '🌙';
    }

    return Text(
      name == null ? '$greeting $emoji' : '$greeting, $name $emoji',
      style: const TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.bold,
        color: AppColors.navy,
      ),
    );
  }
}
