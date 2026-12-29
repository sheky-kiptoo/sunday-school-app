import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/admin_service.dart';
import '../services/sunday_service.dart';
import '../theme.dart';

class RequestsTab extends StatefulWidget {
  final VoidCallback onChanged; // refreshes the badge on the Teachers tab

  const RequestsTab({super.key, required this.onChanged});

  @override
  State<RequestsTab> createState() => _RequestsTabState();
}

class _RequestsTabState extends State<RequestsTab> {
  late Future<Map<String, dynamic>> future;

  @override
  void initState() {
    super.initState();
    future = load();
  }

  Future<Map<String, dynamic>> load() async {
    final requests = await AdminService.absenceRequests();
    final names = await AdminService.nameMap();
    return {'requests': requests, 'names': names};
  }

  void reload() {
    setState(() {
      future = load();
    });
    widget.onChanged();
  }

  void message(String title, String text) {
    Get.snackbar(
      title,
      text,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
    );
  }

  Future<void> chooseSubstitute(Map<String, dynamic> r) async {
    final date = DateTime.parse(r['service_date'] as String);
    final List<Map<String, dynamic>> candidates;
    try {
      candidates = await AdminService.substituteCandidates(
        date,
        r['teacher_id'] as String,
      );
    } catch (e) {
      message('Could not load', 'Check your internet and try again.');
      return;
    }
    if (!mounted) return;

    final picked = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Who will cover?'),
        children: [
          if (candidates.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No other teachers with a name yet. Ask teachers to set '
                'their name under Profile.',
              ),
            ),
          for (final c in candidates)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, c['id'] as String),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c['name'] as String,
                    style: const TextStyle(fontSize: 17),
                  ),
                  Text(
                    c['busy'] == null
                        ? 'Not teaching this month'
                        : 'Teaching ${c['busy']} this month',
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    if (picked == null) return;

    try {
      await AdminService.assignSubstitute(r['id'] as String, picked);
      reload();
      message('Substitute', 'Saved. They will see it on their Home screen.');
    } catch (e) {
      message('Could not save', 'Check your internet and try again.');
    }
  }

  Future<void> removeSubstitute(String requestId) async {
    try {
      await AdminService.assignSubstitute(requestId, null);
      reload();
    } catch (e) {
      message('Could not save', 'Check your internet and try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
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
                    FilledButton(onPressed: reload, child: const Text('Retry')),
                  ],
                ),
              );
            }

            final requests =
                snapshot.data!['requests'] as List<Map<String, dynamic>>;
            final names = snapshot.data!['names'] as Map<String, String>;

            if (requests.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    "No requests.\nWhen a teacher can't make it, "
                    'it will appear here.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async => reload(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  for (final r in requests)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "${names[r['teacher_id']] ?? 'A teacher'} can't make it",
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${r['classes']?['name'] ?? ''} • '
                              '${SundayService.prettyDate(DateTime.parse(r['service_date'] as String))}',
                            ),
                            if ((r['reason'] as String?)?.isNotEmpty ?? false)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text('Reason: ${r['reason']}'),
                              ),
                            const SizedBox(height: 10),
                            if (r['status'] == 'covered') ...[
                              Text(
                                'Covered by ${names[r['substitute_id']] ?? 'a substitute'}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Wrap(
                                spacing: 8,
                                children: [
                                  TextButton(
                                    onPressed: () => chooseSubstitute(r),
                                    child: const Text('Change'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        removeSubstitute(r['id'] as String),
                                    child: const Text('Remove'),
                                  ),
                                ],
                              ),
                            ] else
                              FilledButton.icon(
                                onPressed: () => chooseSubstitute(r),
                                icon: const Icon(Icons.person_add_alt),
                                label: const Text('Find substitute'),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
