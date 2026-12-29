import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/event_service.dart';
import '../services/sunday_service.dart';
import '../theme.dart';

class EventFormScreen extends StatefulWidget {
  final Map<String, dynamic>? event; // null means a new event

  const EventFormScreen({super.key, this.event});

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final titleController = TextEditingController();
  final timeController = TextEditingController();
  final locationController = TextEditingController();
  final descriptionController = TextEditingController();

  late DateTime date;
  String audience = 'everyone';
  bool approved = false;
  bool saving = false;

  bool get isEdit => widget.event != null;

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    date = e == null
        ? SundayService.thisSunday()
        : DateTime.parse(e['event_date'] as String);
    if (e != null) {
      titleController.text = e['title'] as String;
      timeController.text = (e['event_time'] as String?) ?? '';
      locationController.text = (e['location'] as String?) ?? '';
      descriptionController.text = (e['description'] as String?) ?? '';
      audience = e['audience'] as String;
      approved = e['status'] == 'approved';
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    timeController.dispose();
    locationController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  void message(String title, String text) {
    Get.snackbar(
      title,
      text,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
    );
  }

  String? orNull(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => date = picked);
  }

  Future<void> save(bool approve) async {
    if (titleController.text.trim().isEmpty) {
      message('Event', 'Please give the event a title');
      return;
    }
    setState(() => saving = true);
    try {
      await EventService.save(
        id: widget.event?['id'] as String?,
        title: titleController.text.trim(),
        date: date,
        time: orNull(timeController),
        location: orNull(locationController),
        description: orNull(descriptionController),
        audience: audience,
        approved: approve,
      );
      Get.back(result: true);
    } catch (e) {
      message('Could not save', 'Check your internet and try again.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this event?'),
        content: const Text('Teachers will no longer see it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await EventService.delete(widget.event!['id'] as String);
      Get.back(result: true);
    } catch (e) {
      message('Could not delete', 'Check your internet and try again.');
    }
  }

  Widget heading(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppColors.navy,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit event' : 'New event'),
        actions: [
          if (isEdit)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete',
              onPressed: delete,
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: saving ? null : () => save(false),
                  child: Text(approved ? 'Back to draft' : 'Save as draft'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: saving ? null : () => save(true),
                  child: saving
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        )
                      : Text(
                          approved ? 'Save changes' : 'Save & approve',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              heading('Event'),
              TextField(
                controller: titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              heading('Date'),
              OutlinedButton.icon(
                onPressed: pickDate,
                icon: const Icon(Icons.calendar_month),
                label: Text(SundayService.prettyDate(date)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: timeController,
                decoration: const InputDecoration(
                  labelText: 'Time (optional, e.g. 9:00 AM)',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: locationController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Where (optional)',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: descriptionController,
                minLines: 3,
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Details (optional)',
                  alignLabelWithHint: true,
                ),
              ),
              heading('Who is it for?'),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment<String>(
                    value: 'everyone',
                    label: Text('Everyone'),
                  ),
                  ButtonSegment<String>(
                    value: 'teachers',
                    label: Text('Teachers only'),
                  ),
                ],
                selected: {audience},
                onSelectionChanged: (s) => setState(() => audience = s.first),
              ),
              const SizedBox(height: 8),
              const Text(
                'Everyone means teachers and, later, the children. '
                'Teachers only suits meetings and planning.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
