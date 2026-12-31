import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/admin_service.dart';

Future<void> showClassTimeDialog(BuildContext context) async {
  final times = await AdminService.classTimes();
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (_) =>
        _ClassTimeDialog(start: times['start']!, end: times['end']!),
  );
}

class _ClassTimeDialog extends StatefulWidget {
  final int start;
  final int end;

  const _ClassTimeDialog({required this.start, required this.end});

  @override
  State<_ClassTimeDialog> createState() => _ClassTimeDialogState();
}

class _ClassTimeDialogState extends State<_ClassTimeDialog> {
  late int start = widget.start;
  late int end = widget.end;
  bool saving = false;
  String? error;

  String label(int m) {
    final h = m ~/ 60;
    final min = m % 60;
    final hour = h % 12 == 0 ? 12 : h % 12;
    return '$hour:${min.toString().padLeft(2, '0')} ${h < 12 ? 'AM' : 'PM'}';
  }

  Future<void> pick(bool isStart) async {
    final current = isStart ? start : end;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null) return;
    setState(() {
      final m = picked.hour * 60 + picked.minute;
      if (isStart) {
        start = m;
      } else {
        end = m;
      }
      error = null;
    });
  }

  Future<void> save() async {
    if (end <= start) {
      setState(() => error = 'The end time must be after the start time');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await AdminService.saveClassTimes(start, end);
      if (!mounted) return;
      Navigator.pop(context);
      Get.snackbar(
        'Saved',
        'Class time is now ${label(start)} to ${label(end)}.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Could not save. Check your internet and try again.';
          saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Class time'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'The app uses this to tell admins whether a register was taken '
            'before, during or after class.',
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: saving ? null : () => pick(true),
            icon: const Icon(Icons.schedule),
            label: Text('Starts ${label(start)}'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: saving ? null : () => pick(false),
            icon: const Icon(Icons.schedule),
            label: Text('Ends ${label(end)}'),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(error!, style: TextStyle(color: Colors.red.shade700)),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: saving ? null : save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
