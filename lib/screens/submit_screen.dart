import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/sunday_service.dart';
import '../theme.dart';

class SubmitScreen extends StatefulWidget {
  final int classId;
  final String className;
  final DateTime sunday;
  final bool isCover; // true when the teacher is covering a class
  final String? presetCoveredFor; // set when an admin asked them to cover

  const SubmitScreen({
    super.key,
    required this.classId,
    required this.className,
    required this.sunday,
    required this.isCover,
    this.presetCoveredFor,
  });

  @override
  State<SubmitScreen> createState() => _SubmitScreenState();
}

class _SubmitScreenState extends State<SubmitScreen> {
  static const progressOptions = [
    'Completed the lesson',
    'Partly completed',
    'Did not start',
  ];

  final offeringController = TextEditingController();
  final disturbancesController = TextEditingController();
  final notesController = TextEditingController();

  String? progress;
  bool substituting = false;
  String? coveredFor;
  List<Map<String, dynamic>> teachers = [];
  bool alreadySubmitted = false;
  bool loading = true;
  bool saving = false;
  String? loadError;

  @override
  void initState() {
    super.initState();
    substituting = widget.isCover;
    coveredFor = widget.presetCoveredFor;
    load();
  }

  @override
  void dispose() {
    offeringController.dispose();
    disturbancesController.dispose();
    notesController.dispose();
    super.dispose();
  }

  String formatAmount(num n) =>
      n == n.roundToDouble() ? n.toInt().toString() : n.toString();

  Future<void> load() async {
    setState(() {
      loading = true;
      loadError = null;
    });
    try {
      final offering = await SundayService.myOffering(
        widget.classId,
        widget.sunday,
      );
      final feedback = await SundayService.myFeedback(widget.sunday);
      final record = await SundayService.myTeachingRecord(widget.sunday);

      // The teacher list is optional, so a failure here must not block submit
      List<Map<String, dynamic>> names = [];
      try {
        names = await SundayService.otherTeachers();
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        teachers = names;
        if (offering != null) {
          offeringController.text = formatAmount(offering['amount'] as num);
        }
        if (feedback != null) {
          progress = feedback['progress'] as String?;
          disturbancesController.text =
              (feedback['disturbances'] as String?) ?? '';
          notesController.text = (feedback['notes'] as String?) ?? '';
        }
        if (record != null) {
          substituting = record['is_substitute'] as bool;
          coveredFor = (record['covered_for'] as String?) ?? coveredFor;
        }
        if (widget.isCover) substituting = true;
        alreadySubmitted = record != null;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loadError = 'Could not load. Check your internet.';
        loading = false;
      });
    }
  }

  Future<void> submit() async {
    final amount = double.tryParse(offeringController.text.trim());
    if (amount == null || amount < 0) {
      Get.snackbar(
        'Offering',
        'Please enter the offering amount (0 if there was none)',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
      return;
    }
    setState(() => saving = true);
    try {
      await SundayService.submitSunday(
        sunday: widget.sunday,
        classId: widget.classId,
        offering: amount,
        progress: progress,
        disturbances: disturbancesController.text.trim().isEmpty
            ? null
            : disturbancesController.text.trim(),
        notes: notesController.text.trim().isEmpty
            ? null
            : notesController.text.trim(),
        isSubstitute: substituting,
        coveredFor: coveredFor,
      );
      setState(() => alreadySubmitted = true);
      Get.snackbar(
        'Submitted',
        'Thank you! Your Sunday has been recorded.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } catch (e) {
      Get.snackbar(
        'Could not submit',
        'Check your internet and try again.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget choice({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.navy,
      backgroundColor: AppColors.surface,
      side: const BorderSide(color: AppColors.border),
      labelStyle: TextStyle(
        color: selected ? AppColors.background : null,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget heading(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 8),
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
      appBar: AppBar(title: const Text('Finish & submit')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : loadError != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(loadError!),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: load, child: const Text('Retry')),
                ],
              ),
            )
          : Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      '${widget.className} • '
                      '${SundayService.prettyDate(widget.sunday)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      alreadySubmitted
                          ? 'You already submitted today. '
                                'You can edit and submit again.'
                          : 'Save the register first. Submitting also '
                                'records that you taught today.',
                    ),

                    heading('Offering'),
                    TextField(
                      controller: offeringController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Amount collected',
                        prefixText: 'KSh ',
                      ),
                    ),

                    heading('How did the lesson go?'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final option in progressOptions)
                          choice(
                            label: option,
                            selected: progress == option,
                            onTap: () => setState(() => progress = option),
                          ),
                      ],
                    ),

                    heading('Disturbances'),
                    TextField(
                      controller: disturbancesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Anything that disrupted the class?',
                      ),
                    ),

                    heading('Notes'),
                    TextField(
                      controller: notesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Anything the admins should know?',
                      ),
                    ),

                    heading('Substituting?'),
                    Card(
                      child: SwitchListTile(
                        title: const Text("I'm covering for another teacher"),
                        value: substituting,
                        onChanged: widget.isCover
                            ? null
                            : (v) => setState(() {
                                substituting = v;
                                if (!v) coveredFor = null;
                              }),
                      ),
                    ),
                    if (substituting) ...[
                      const SizedBox(height: 8),
                      const Text('Who are you covering for? (optional)'),
                      const SizedBox(height: 8),
                      if (teachers.isEmpty)
                        const Text(
                          'No teacher names available yet. '
                          'You can still submit.',
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final t in teachers)
                              choice(
                                label: t['full_name'] as String,
                                selected: coveredFor == t['id'],
                                onTap: () => setState(() {
                                  coveredFor = coveredFor == t['id']
                                      ? null
                                      : t['id'] as String;
                                }),
                              ),
                          ],
                        ),
                    ],

                    const SizedBox(height: 28),
                    SizedBox(
                      height: 52,
                      child: FilledButton(
                        onPressed: saving ? null : submit,
                        child: saving
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                ),
                              )
                            : const Text(
                                'Submit',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }
}
