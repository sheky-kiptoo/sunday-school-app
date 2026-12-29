import 'package:flutter/material.dart';

import '../theme.dart';

class AppNotice {
  final IconData icon;
  final String title;
  final String body;

  const AppNotice({
    required this.icon,
    required this.title,
    required this.body,
  });
}

class NotificationsScreen extends StatelessWidget {
  final List<AppNotice> items;

  const NotificationsScreen({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: items.isEmpty
          ? const Center(child: Text('Nothing new right now.'))
          : Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final n in items)
                      Card(
                        child: ListTile(
                          leading: Icon(n.icon, color: AppColors.navy),
                          title: Text(
                            n.title,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(n.body),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
