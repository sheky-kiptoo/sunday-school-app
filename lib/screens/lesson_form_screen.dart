import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/admin_service.dart';
import '../services/sunday_service.dart';
import '../theme.dart';

class LessonFormScreen extends StatefulWidget {
  final Map<String, dynamic>? lesson;

  const LessonFormScreen({super.key, this.lesson});

  @override
  State<LessonFormScreen> createState() => _LessonFormScreenState();
}

class _LessonFormScreenState extends State<LessonFormScreen> {
  final titleController = TextEditingController();
  final scriptureController = TextEditingController();
  final verseController = TextEditingController();
  final contentController = TextEditingController();
  final videoController = TextEditingController();
  final kidsController = TextEditingController();
  final puzzleController = TextEditingController();

  late DateTime date;
  int? classId;
  bool approved = false;
  List<Map<String, dynamic>> classes = [];
  bool loading = true;
  bool saving = false;

  bool get isEdit => widget.lesson != null;

  @override
  void initState() {
    super.initState();
    final l = widget.lesson;
    date = l == null
        ? SundayService.thisSunday()
        : DateTime.parse(l['service_date'] as String);
    if (l != null) {
      classId = l['class_id'] as int;
      titleController.text = l['title'] as String;
      scriptureController.text = (l['scripture'] as String?) ?? '';
      verseController.text = (l['memory_verse'] as String?) ?? '';
      contentController.text = (l['content'] as String?) ?? '';
      kidsController.text = (l['kids_summary'] as String?) ?? '';
      puzzleController.text = (l['puzzle_words'] as String?) ?? '';
      videoController.text = (l['video_url'] as String?) ?? '';
      approved = l['status'] == 'approved';
    }
    loadClasses();
  }

  @override
  void dispose() {
    titleController.dispose();
    scriptureController.dispose();
    verseController.dispose();
    contentController.dispose();
    videoController.dispose();
    kidsController.dispose();
    puzzleController.dispose();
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

  Future<void> loadClasses() async {
    try {
      final list = await AdminService.classesWithAges();
      if (!mounted) return;
      setState(() {
        classes = list;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      message('Classes', 'Could not load the classes. Check your internet.');
    }
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date.weekday == DateTime.sunday
          ? date
          : SundayService.thisSunday(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
      selectableDayPredicate: (d) => d.weekday == DateTime.sunday,
    );
    if (picked != null) setState(() => date = picked);
  }

  Future<void> copyPrompt() async {
    if (classId == null) {
      message('Prompt', 'Choose a class first');
      return;
    }
    final c = classes.firstWhere((c) => c['id'] == classId);
    final minAge = c['min_age'] as int;
    final maxAge = c['max_age'] as int;
    final ages = minAge == 0 ? 'under ${maxAge + 1}' : '$minAge to $maxAge';

    final prompt =
        '''
I need a Sunday school lesson for the ${c['name']} class (children aged $ages) for ${SundayService.prettyDate(date)}.

The theme or Bible passage is: [TYPE THE THEME OR PASSAGE HERE]

Please reply in exactly this format, using these six labels:
TITLE: a short, child-friendly title
SCRIPTURE: the Bible passage
MEMORY VERSE: one short verse with its reference
LESSON: a lesson of about 20 to 30 minutes with an opening question, the Bible story told simply, three discussion questions, one simple activity, and a closing prayer
FOR CHILDREN: a very short, friendly retelling for the children themselves, in 4 to 6 simple sentences, with no questions
KEY WORDS: 6 to 8 single words from the story, separated by commas, for a word search

Use simple words for this age group, stay faithful to the Bible passage, and avoid anything frightening for young children.''';

    await Clipboard.setData(ClipboardData(text: prompt));
    message('Prompt copied', 'Paste it into ChatGPT and fill in the theme.');
  }

  Map<String, String> parseReply(String text) {
    const keys = [
      'TITLE',
      'SCRIPTURE',
      'MEMORY VERSE',
      'LESSON',
      'FOR CHILDREN',
      'KEY WORDS',
    ];
    final parts = <String, StringBuffer>{};
    String? current;

    for (final line in text.split('\n')) {
      final cleaned = line.replaceAll('*', '').trim();
      String? matched;
      for (final k in keys) {
        if (cleaned.toUpperCase().startsWith('$k:')) {
          matched = k;
          break;
        }
      }
      if (matched != null) {
        current = matched;
        parts[matched] = StringBuffer(
          cleaned.substring(matched.length + 1).trim(),
        );
      } else if (current != null) {
        parts[current]!.write('\n${line.replaceAll('**', '')}');
      }
    }
    return {for (final e in parts.entries) e.key: e.value.toString().trim()};
  }

  Future<void> pasteReply() async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => const _PasteReplyDialog(),
    );
    if (text == null || text.trim().isEmpty) return;

    final p = parseReply(text);
    if (p.isEmpty) {
      message(
        'Could not read it',
        'I could not find TITLE:, SCRIPTURE:, MEMORY VERSE: or LESSON: in that text.',
      );
      return;
    }
    setState(() {
      if (p['TITLE'] != null) titleController.text = p['TITLE']!;
      if (p['SCRIPTURE'] != null) scriptureController.text = p['SCRIPTURE']!;
      if (p['MEMORY VERSE'] != null) verseController.text = p['MEMORY VERSE']!;
      if (p['LESSON'] != null) contentController.text = p['LESSON']!;
      if (p['FOR CHILDREN'] != null) kidsController.text = p['FOR CHILDREN']!;
      if (p['KEY WORDS'] != null) puzzleController.text = p['KEY WORDS']!;
    });
    message('Filled in', 'Please review and edit it before saving.');
  }

  String? orNull(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> save(bool approve) async {
    if (classId == null) {
      message('Lesson', 'Please choose a class');
      return;
    }
    if (titleController.text.trim().isEmpty ||
        contentController.text.trim().isEmpty) {
      message('Lesson', 'Please fill in the title and the lesson');
      return;
    }
    setState(() => saving = true);
    try {
      await AdminService.saveLesson(
        id: widget.lesson?['id'] as String?,
        date: date,
        classId: classId!,
        title: titleController.text.trim(),
        scripture: orNull(scriptureController),
        memoryVerse: orNull(verseController),
        content: contentController.text.trim(),
        kidsSummary: orNull(kidsController),
        puzzleWords: orNull(puzzleController),
        videoUrl: orNull(videoController),
        approved: approve,
      );
      Get.back(result: true);
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        message(
          'Already exists',
          'That class already has a lesson on this date. '
              'Open it from the list to edit it.',
        );
      } else {
        message('Could not save', e.message);
      }
    } catch (e) {
      message('Could not save', 'Check your internet and try again.');
    } finally {
      if (mounted) setState(() => saving = false);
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
      appBar: AppBar(title: Text(isEdit ? 'Edit lesson' : 'New lesson')),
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
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    heading('Sunday'),
                    OutlinedButton.icon(
                      onPressed: pickDate,
                      icon: const Icon(Icons.calendar_month),
                      label: Text(SundayService.prettyDate(date)),
                    ),
                    heading('Class'),
                    DropdownButtonFormField<int>(
                      initialValue: classId,
                      hint: const Text('Choose a class'),
                      items: [
                        for (final c in classes)
                          DropdownMenuItem<int>(
                            value: c['id'] as int,
                            child: Text(c['name'] as String),
                          ),
                      ],
                      onChanged: (v) => setState(() => classId = v),
                    ),
                    heading('AI helper'),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: copyPrompt,
                            icon: const Icon(Icons.copy),
                            label: const Text('Copy AI prompt'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: pasteReply,
                            icon: const Icon(Icons.auto_fix_high),
                            label: const Text('Paste AI reply'),
                          ),
                        ),
                      ],
                    ),
                    heading('Lesson'),
                    TextField(
                      controller: titleController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Title'),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: scriptureController,
                      decoration: const InputDecoration(
                        labelText: 'Scripture (e.g. Psalm 23)',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: verseController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Memory verse',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: contentController,
                      minLines: 8,
                      maxLines: null,
                      decoration: const InputDecoration(
                        labelText: 'Lesson content',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: kidsController,
                      minLines: 3,
                      maxLines: null,
                      decoration: const InputDecoration(
                        labelText: 'For children (what they read)',
                        helperText:
                            'A short, simple retelling. Not the teacher notes.',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: puzzleController,
                      decoration: const InputDecoration(
                        labelText: 'Word search words (optional)',
                        helperText: 'Single words, separated by commas',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: videoController,
                      minLines: 2,
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      decoration: const InputDecoration(
                        labelText: 'Songs & videos (optional)',
                        helperText: 'One per line: Title | link',
                        alignLabelWithHint: true,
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

class _PasteReplyDialog extends StatefulWidget {
  const _PasteReplyDialog();

  @override
  State<_PasteReplyDialog> createState() => _PasteReplyDialogState();
}

class _PasteReplyDialogState extends State<_PasteReplyDialog> {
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
      title: const Text('Paste the AI reply'),
      content: SizedBox(
        width: 500,
        child: TextField(
          controller: controller,
          minLines: 8,
          maxLines: 12,
          decoration: const InputDecoration(
            hintText: 'Paste the whole reply from ChatGPT here',
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: const Text('Fill in the form'),
        ),
      ],
    );
  }
}