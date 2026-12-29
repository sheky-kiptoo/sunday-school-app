import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/report_service.dart';
import '../services/sunday_service.dart';
import '../services/visitor_service.dart';
import '../theme.dart';
import '../widgets/report_widgets.dart';

class VisitorsScreen extends StatefulWidget {
  const VisitorsScreen({super.key});

  @override
  State<VisitorsScreen> createState() => _VisitorsScreenState();
}

class _VisitorsScreenState extends State<VisitorsScreen> {
  late Future<Map<String, dynamic>> future;

  @override
  void initState() {
    super.initState();
    future = load();
  }

  Future<Map<String, dynamic>> load() async {
    final results = await Future.wait([
      VisitorService.visitors(),
      VisitorService.allChildren(),
      SundayService.allClasses(),
    ]);
    return {
      'visitors': results[0],
      'children': results[1],
      'classes': results[2],
    };
  }

  void reload() {
    setState(() {
      future = load();
    });
  }

  void message(String title, String text) {
    Get.snackbar(
      title,
      text,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
    );
  }

  String nameOf(Map<String, dynamic> s) {
    final initial = (s['last_initial'] as String?) ?? '';
    final name = s['first_name'] as String;
    return initial.isEmpty ? name : '$name $initial.';
  }

  String statusText(Map<String, dynamic> v) {
    switch (v['status'] as String) {
      case 'stopped':
        return 'Came once and has not been back';
      case 'lapsed':
        return 'Not seen for ${v['missed']} Sundays';
      case 'new':
        return 'First visit';
      case 'none':
        return 'Not marked present yet';
      default:
        return 'Came ${v['attended']} of ${v['held']} Sundays';
    }
  }

  // ---------- actions ----------

  Future<void> makeMember(Map<String, dynamic> s) async {
    try {
      await VisitorService.makeMember(s['id'] as String);
      reload();
      message('Welcome!', '${nameOf(s)} is now a regular member.');
    } catch (_) {
      message('Could not save', 'Check your internet and try again.');
    }
  }

  Future<void> moveClass(
    Map<String, dynamic> s,
    List<Map<String, dynamic>> classes,
  ) async {
    final picked = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Move ${nameOf(s)} to...'),
        children: [
          for (final c in classes)
            if (c['id'] != s['class_id'])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, c['id'] as int),
                child: Text(
                  c['name'] as String,
                  style: const TextStyle(fontSize: 17),
                ),
              ),
        ],
      ),
    );
    if (picked == null) return;
    try {
      await VisitorService.moveToClass(s['id'] as String, picked);
      reload();
      message('Moved', '${nameOf(s)} has changed class.');
    } catch (_) {
      message('Could not save', 'Check your internet and try again.');
    }
  }

  Future<void> openPerson(
    Map<String, dynamic> s,
    List<Map<String, dynamic>> classes,
    bool isVisitor,
  ) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                nameOf(s),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(height: 1),
            if (isVisitor)
              ListTile(
                leading: const Icon(Icons.how_to_reg_outlined),
                title: const Text('Make a regular member'),
                onTap: () => Navigator.pop(context, 'member'),
              ),
            ListTile(
              leading: const Icon(Icons.swap_horiz),
              title: const Text('Move to another class'),
              onTap: () => Navigator.pop(context, 'move'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'member') await makeMember(s);
    if (choice == 'move') await moveClass(s, classes);
  }

  Future<void> addChildren() async {
    final List<Map<String, dynamic>> classes;
    try {
      classes = await SundayService.allClasses();
    } catch (_) {
      message('Could not load', 'Check your internet and try again.');
      return;
    }
    if (!mounted) return;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _AddChildrenDialog(classes: classes),
    );
    if (result == null) return;
    reload();
    final added = result['added'] as int;
    final skipped = result['skipped'] as int;
    message(
      'Added',
      '$added ${added == 1 ? 'child' : 'children'} to ${result['className']}'
          '${skipped > 0 ? ' ($skipped already there)' : ''}',
    );
  }

  // ---------- Visitors tab ----------

  Widget dots(List<bool> flags) {
    final shown = flags.length > 12 ? flags.sublist(flags.length - 12) : flags;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final present in shown)
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: present ? AppColors.navy : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: present
                    ? AppColors.navy
                    : AppColors.navy.withValues(alpha: 0.35),
                width: 2,
              ),
            ),
          ),
      ],
    );
  }

  Widget visitorCard(
    Map<String, dynamic> v,
    List<Map<String, dynamic>> classes,
  ) {
    final flags = (v['flags'] as List).cast<bool>();
    final className = (v['classes']?['name'] as String?) ?? '';
    final firstVisit = ReportService.shortDate(
      DateTime.parse(v['first_visit_date'] as String),
    );
    final ready = v['status'] == 'ready';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => openPerson(v, classes, true),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      nameOf(v),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (ready)
                    FilledButton(
                      onPressed: () => makeMember(v),
                      child: const Text('Make member'),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text('$className • first visit $firstVisit'),
              if (flags.isNotEmpty) ...[
                const SizedBox(height: 10),
                dots(flags),
              ],
              const SizedBox(height: 8),
              Text(
                statusText(v),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> group(
    String heading,
    String hint,
    List<Map<String, dynamic>> list,
    List<Map<String, dynamic>> classes,
  ) {
    if (list.isEmpty) return [];
    return [
      Padding(
        padding: const EdgeInsets.only(top: 18),
        child: Text(
          heading,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
            color: AppColors.navy,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 6),
        child: Text(
          hint,
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ),
      for (final v in list) visitorCard(v, classes),
    ];
  }

  Widget visitorsTab(Map<String, dynamic> data) {
    final visitors = data['visitors'] as List<Map<String, dynamic>>;
    final classes = data['classes'] as List<Map<String, dynamic>>;

    if (visitors.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No visitors right now.\nVisitors added from a register show up here.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    List<Map<String, dynamic>> only(List<String> statuses) =>
        visitors.where((v) => statuses.contains(v['status'])).toList();

    final ready = only(['ready']);
    final followUp = only(['stopped', 'lapsed']);
    final fresh = only(['new', 'none']);
    final returning = only(['returning']);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: RefreshIndicator(
          onRefresh: () async => reload(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              HeroCard(
                label: 'Visitors on the books',
                value: '${visitors.length}',
                captions: [
                  '${ready.length} ready to join • ${followUp.length} to follow up',
                ],
              ),
              ...group(
                'READY TO JOIN',
                'Has come 3 or more Sundays. Make them a regular member.',
                ready,
                classes,
              ),
              ...group(
                'FOLLOW UP',
                'Came once and has not been back, or not seen for 3 Sundays.',
                followUp,
                classes,
              ),
              ...group('NEW', 'Their first visit.', fresh, classes),
              ...group(
                'COMING BACK',
                'Has visited twice and is settling in.',
                returning,
                classes,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Children tab ----------

  Widget childrenTab(Map<String, dynamic> data) {
    final children = data['children'] as List<Map<String, dynamic>>;
    final classes = data['classes'] as List<Map<String, dynamic>>;
    final members = children.where((c) => c['is_visitor'] != true).length;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: RefreshIndicator(
          onRefresh: () async => reload(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              HeroCard(
                label: 'Children on the register',
                value: '${children.length}',
                captions: [
                  '$members regular members • ${children.length - members} visitors',
                ],
              ),
              const SizedBox(height: 12),
              for (final c in classes)
                Builder(
                  builder: (context) {
                    final list = children
                        .where((s) => s['class_id'] == c['id'])
                        .toList();
                    return Card(
                      child: ExpansionTile(
                        shape: const Border(),
                        collapsedShape: const Border(),
                        title: Text(
                          '${c['name']}  •  ${list.length}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        children: [
                          if (list.isEmpty)
                            const ListTile(
                              dense: true,
                              title: Text('No children yet'),
                            ),
                          for (final s in list)
                            ListTile(
                              dense: true,
                              title: Text(nameOf(s)),
                              trailing: s['is_visitor'] == true
                                  ? const Text(
                                      'Visitor',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.gold,
                                      ),
                                    )
                                  : null,
                              onTap: () =>
                                  openPerson(s, classes, s['is_visitor'] == true),
                            ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Children & visitors'),
          bottom: TabBar(
            labelColor: AppColors.background,
            unselectedLabelColor: AppColors.background.withValues(alpha: 0.7),
            indicatorColor: AppColors.gold,
            tabs: const [Tab(text: 'Visitors'), Tab(text: 'Children')],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: addChildren,
          elevation: 0,
          backgroundColor: AppColors.navy,
          foregroundColor: AppColors.background,
          icon: const Icon(Icons.group_add),
          label: const Text('Add children'),
        ),
        body: FutureBuilder<Map<String, dynamic>>(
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
            return TabBarView(
              children: [
                visitorsTab(snapshot.data!),
                childrenTab(snapshot.data!),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AddChildrenDialog extends StatefulWidget {
  final List<Map<String, dynamic>> classes;

  const _AddChildrenDialog({required this.classes});

  @override
  State<_AddChildrenDialog> createState() => _AddChildrenDialogState();
}

class _AddChildrenDialogState extends State<_AddChildrenDialog> {
  final controller = TextEditingController();
  int? classId;
  bool saving = false;
  String? error;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> add() async {
    if (classId == null) {
      setState(() => error = 'Please choose a class');
      return;
    }
    if (VisitorService.parseNames(controller.text).isEmpty) {
      setState(() => error = 'Please type at least one name');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final r = await VisitorService.addChildren(classId!, controller.text);
      if (!mounted) return;
      final className =
          widget.classes.firstWhere((c) => c['id'] == classId)['name'];
      Navigator.pop(context, {
        'added': r['added'],
        'skipped': r['skipped'],
        'className': className,
      });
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
    final count = VisitorService.parseNames(controller.text).length;

    return AlertDialog(
      scrollable: true,
      title: const Text('Add children'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<int>(
              initialValue: classId,
              hint: const Text('Choose a class'),
              items: [
                for (final c in widget.classes)
                  DropdownMenuItem<int>(
                    value: c['id'] as int,
                    child: Text(c['name'] as String),
                  ),
              ],
              onChanged: saving ? null : (v) => setState(() => classId = v),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              minLines: 6,
              maxLines: 10,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Names, one per line',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              count == 0
                  ? 'First name is enough. If two children share a name, add '
                      'the last initial (Mary W). Only the first name and one '
                      'initial are saved.'
                  : '$count ${count == 1 ? 'name' : 'names'} found',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  error!,
                  style: TextStyle(color: Colors.red.shade700),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: saving ? null : add,
          child: saving
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 3),
                )
              : const Text('Add'),
        ),
      ],
    );
  }
}