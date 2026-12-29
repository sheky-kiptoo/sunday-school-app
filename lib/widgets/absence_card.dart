import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../services/sunday_service.dart';

class AbsenceCard extends StatefulWidget {
  final Map<String, dynamic>? request;
  final String? substituteName;
  final int classId;
  final String className;
  final DateTime sunday;
  final VoidCallback onChanged;

  const AbsenceCard({
    super.key,
    required this.request,
    required this.substituteName,
    required this.classId,
    required this.className,
    required this.sunday,
    required this.onChanged,
  });

  @override
  State<AbsenceCard> createState() => _AbsenceCardState();
}

class _AbsenceCardState extends State<AbsenceCard> {
  bool busy = false;

  void message(String title, String text) {
    Get.snackbar(
      title,
      text,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
    );
  }

  Future<void> requestAbsence() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _ReasonDialog(),
    );
    if (reason == null) return; // they cancelled
    setState(() => busy = true);
    try {
      await SundayService.requestAbsence(
        classId: widget.classId,
        sunday: widget.sunday,
        reason: reason.isEmpty ? null : reason,
      );
      widget.onChanged();
      message(
        'Request sent',
        'The admins can see it. Please also tell them on WhatsApp.',
      );
    } catch (e) {
      message('Could not send', 'Check your internet and try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> cancelRequest() async {
    setState(() => busy = true);
    try {
      await SundayService.cancelAbsenceRequest(widget.request!['id'] as String);
      widget.onChanged();
      message(
        'Request cancelled',
        "You're teaching ${widget.className} again.",
      );
    } catch (e) {
      message('Could not cancel', 'Check your internet and try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> copyMessage() async {
    final reason = (widget.request?['reason'] as String?) ?? '';
    final date = SundayService.prettyDate(widget.sunday);
    final extra = reason.isEmpty ? '' : ' Reason: $reason.';
    final text =
        "Hello, I'm sorry, I can't teach ${widget.className} on "
        '$date.$extra Please help find a substitute. Thank you.';
    await Clipboard.setData(ClipboardData(text: text));
    message('Copied', 'Paste it in the teachers WhatsApp group.');
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;

    if (r == null) {
      return SizedBox(
        height: 48,
        child: OutlinedButton.icon(
          onPressed: busy ? null : requestAbsence,
          icon: const Icon(Icons.event_busy),
          label: const Text("I can't make it this Sunday"),
        ),
      );
    }

    final covered = r['status'] == 'covered';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              covered ? 'Your class is covered' : 'Waiting for a substitute',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              covered
                  ? '${widget.substituteName ?? 'A substitute'} will teach '
                        '${widget.className}. Thank you for letting us know.'
                  : "The admins can see that you can't make it. They will find "
                        'someone to cover ${widget.className}.',
            ),
            if (!covered) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: copyMessage,
                    icon: const Icon(Icons.copy),
                    label: const Text('Copy message for WhatsApp'),
                  ),
                  TextButton(
                    onPressed: busy ? null : cancelRequest,
                    child: const Text('Cancel request'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog();

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text("You can't make it?"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('The admins will be told so they can find a substitute.'),
          const SizedBox(height: 14),
          TextField(
            controller: controller,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Reason (optional)'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text.trim()),
          child: const Text('Send request'),
        ),
      ],
    );
  }
}
