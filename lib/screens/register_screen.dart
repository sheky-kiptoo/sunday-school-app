import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/sunday_service.dart';
import '../theme.dart';

class RegisterScreen extends StatefulWidget {
  final int classId;
  final String className;
  final DateTime sunday;

  const RegisterScreen({
    super.key,
    required this.classId,
    required this.className,
    required this.sunday,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  List<Map<String, dynamic>> students = [];
  // student id -> true (present) or false (absent). No entry = not marked yet.
  final Map<String, bool> marks = {};
  bool loading = true;
  bool saving = false;
  String? loadError;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      loadError = null;
    });
    try {
      final list = await SundayService.studentsInClass(widget.classId);
      final saved = await SundayService.savedAttendance(
        list.map((s) => s['id'] as String).toList(),
        widget.sunday,
      );
      if (!mounted) return;
      setState(() {
        students = list;
        marks
          ..clear()
          ..addAll(saved);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loadError = 'Could not load the register. Check your internet.';
        loading = false;
      });
    }
  }

  int get presentCount => marks.values.where((v) => v).length;
  int get absentCount => marks.values.where((v) => !v).length;
  int get unmarkedCount => students.length - marks.length;

  String displayName(Map<String, dynamic> s) {
    final initial = s['last_initial'] as String?;
    final name = s['first_name'] as String;
    return (initial == null || initial.isEmpty) ? name : '$name $initial.';
  }

  void setMark(String id, bool present) {
    setState(() => marks[id] = present);
  }

  void markAllPresent() {
    setState(() {
      for (final s in students) {
        marks[s['id'] as String] = true;
      }
    });
  }

  Future<void> addVisitor() async {
    final visitor = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _AddVisitorDialog(
        classId: widget.classId,
        className: widget.className,
      ),
    );
    if (visitor == null) return;
    setState(() {
      students.add(visitor);
      marks[visitor['id'] as String] = true; // they are here, so present
    });
  }

  Future<void> save() async {
    if (students.isEmpty) return;
    if (unmarkedCount > 0) {
      Get.snackbar(
        'Register',
        '$unmarkedCount child(ren) not marked yet',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
      return;
    }
    setState(() => saving = true);
    try {
      await SundayService.saveAttendance(widget.sunday, marks);
      Get.snackbar(
        'Register',
        'Attendance saved',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } catch (e) {
      Get.snackbar(
        'Could not save',
        'Check your internet and try again.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget markButton(String id, bool value) {
    final selected = marks[id] == value;
    final color = value ? AppColors.navy : Colors.red.shade700;
    final label = value ? 'Present' : 'Absent';
    if (selected) {
      return FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          minimumSize: const Size(84, 40),
        ),
        onPressed: () => setMark(id, value),
        child: Text(label),
      );
    }
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        minimumSize: const Size(84, 40),
      ),
      onPressed: () => setMark(id, value),
      child: Text(label),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.className} Register')),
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
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Present $presentCount  •  '
                              'Absent $absentCount  •  '
                              'Not marked $unmarkedCount',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: students.isEmpty ? null : markAllPresent,
                            child: const Text('All present'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: students.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'No children in this class yet.\n'
                                  'Add a visitor to get started.',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              itemCount: students.length,
                              itemBuilder: (context, index) {
                                final s = students[index];
                                final id = s['id'] as String;
                                return Card(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                displayName(s),
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 17,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              if (s['is_visitor'] == true)
                                                Text(
                                                  'Visitor',
                                                  style: TextStyle(
                                                    color: AppColors.gold,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        markButton(id, true),
                                        const SizedBox(width: 8),
                                        markButton(id, false),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(52),
                              ),
                              onPressed: addVisitor,
                              icon: const Icon(Icons.person_add),
                              label: const Text('Add visitor'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(52),
                              ),
                              onPressed: saving ? null : save,
                              child: saving
                                  ? const SizedBox(
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 3,
                                      ),
                                    )
                                  : const Text(
                                      'Save register',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _AddVisitorDialog extends StatefulWidget {
  final int classId;
  final String className;

  const _AddVisitorDialog({required this.classId, required this.className});

  @override
  State<_AddVisitorDialog> createState() => _AddVisitorDialogState();
}

class _AddVisitorDialogState extends State<_AddVisitorDialog> {
  final firstNameController = TextEditingController();
  final initialController = TextEditingController();
  bool saving = false;

  @override
  void dispose() {
    firstNameController.dispose();
    initialController.dispose();
    super.dispose();
  }

  Future<void> add() async {
    final name = firstNameController.text.trim();
    final initial = initialController.text.trim();
    if (name.isEmpty) {
      Get.snackbar('Visitor', "Please enter the child's first name");
      return;
    }
    setState(() => saving = true);
    try {
      final row = await SundayService.addVisitor(
        firstName: name,
        lastInitial: initial.isEmpty ? null : initial.toUpperCase(),
        classId: widget.classId,
      );
      if (!mounted) return;
      Navigator.pop(context, row); // hand the new child back to the register
    } catch (e) {
      Get.snackbar(
        'Could not add visitor',
        'Check your internet and try again.',
      );
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Add visitor'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('They will join ${widget.className}.'),
          const SizedBox(height: 16),
          TextField(
            controller: firstNameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'First name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: initialController,
            maxLength: 1,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Last name initial (optional)',
              counterText: '',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: saving ? null : add, child: const Text('Add')),
      ],
    );
  }
}
