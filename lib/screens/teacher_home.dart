import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/event_service.dart';
import '../services/sunday_service.dart';
import '../theme.dart';
import '../widgets/absence_card.dart';
import 'notifications_screen.dart';
import 'my_year_tab.dart';
import 'profile_tab.dart';
import 'register_screen.dart';
import 'submit_screen.dart';
import 'teacher_home_tab.dart';

class TeacherHome extends StatefulWidget {
  const TeacherHome({super.key});

  @override
  State<TeacherHome> createState() => _TeacherHomeState();
}

class _TeacherHomeState extends State<TeacherHome> {
  int tab = 0;
  int myYearVersion = 0; // bumped so My year reloads each time it is opened
  // Set when the teacher picks a class to cover by hand
  int? coverClassId;
  late Future<Map<String, dynamic>> future;

  @override
  void initState() {
    super.initState();
    future = load();
  }

  Future<Map<String, dynamic>> load() async {
    final sunday = SundayService.thisSunday();
    final profile = await AuthService.fetchProfile();
    final assignment = await SundayService.myAssignment(sunday);
    final nextAssignment = await SundayService.myAssignment(
      DateTime(sunday.year, sunday.month + 1, 1),
    );
    final classes = await SundayService.allClasses();
    final myRequest = await SundayService.myAbsenceRequest(sunday);
    final coverRequest = await SundayService.coverRequestForMe(sunday);
    // A failure here must not stop the rest of the Home screen from loading
    List<Map<String, dynamic>> events = [];
    try {
      events = await EventService.upcoming();
    } catch (_) {}

    // id -> name, so notices can say who is involved
    final people = <String, String>{};
    try {
      for (final t in await SundayService.otherTeachers()) {
        people[t['id'] as String] = t['full_name'] as String;
      }
    } catch (_) {}

    String nameOfClass(int? id) {
      for (final c in classes) {
        if (c['id'] == id) return c['name'] as String;
      }
      return '';
    }

    final assignedClassId = assignment?['class_id'] as int?;
    // A class picked by hand wins, then a class an admin asked them to cover
    final classId =
        coverClassId ?? (coverRequest?['class_id'] as int?) ?? assignedClassId;
    final className = classId == null ? null : nameOfClass(classId);
    final lesson = classId == null
        ? null
        : await SundayService.approvedLesson(classId, sunday);
    final isCover = classId != null && classId != assignedClassId;
    final prettyDay = SundayService.prettyDate(sunday);

    // Notifications are worked out from the data, so there is nothing to clear
    final notices = <AppNotice>[];
    if (coverRequest != null) {
      final who =
          people[coverRequest['teacher_id'] as String] ?? 'Another teacher';
      notices.add(
        AppNotice(
          icon: Icons.swap_horiz,
          title: 'You have been asked to cover',
          body:
              "$who can't make it on $prettyDay. "
              'Please teach ${nameOfClass(coverRequest['class_id'] as int)}.',
        ),
      );
    } else if (assignedClassId != null && myRequest == null) {
      notices.add(
        AppNotice(
          icon: Icons.notifications_active_outlined,
          title: "You're teaching this Sunday",
          body:
              '${nameOfClass(assignedClassId)} on $prettyDay. '
              'Read the lesson to prepare.',
        ),
      );
    }

    String? substituteName;
    if (myRequest != null) {
      final subId = myRequest['substitute_id'] as String?;
      substituteName = subId == null ? null : people[subId];
      notices.add(
        AppNotice(
          icon: Icons.event_busy,
          title: 'Your request for $prettyDay',
          body: subId == null
              ? 'Waiting for an admin to find a substitute.'
              : '${substituteName ?? 'A substitute'} will cover your class.',
        ),
      );
    }

    if (nextAssignment != null) {
      final next = DateTime(sunday.year, sunday.month + 1, 1);
      notices.add(
        AppNotice(
          icon: Icons.calendar_month,
          title: 'Next month',
          body:
              'In ${SundayService.monthYear(next)} you will teach '
              '${nextAssignment['classes']?['name'] ?? ''}.',
        ),
      );
    }

    return {
      'profile': profile,
      'sunday': sunday,
      'classes': classes,
      'classId': classId,
      'assignedClassId': assignedClassId,
      'className': className,
      'isCover': isCover,
      'lesson': lesson,
      'myRequest': myRequest,
      'substituteName': substituteName,
      'presetCoveredFor': coverClassId == null
          ? (coverRequest?['teacher_id'] as String?)
          : null,
      'notices': notices,
      'events': events,
    };
  }

  void reload() {
    setState(() {
      future = load();
    });
  }

  Future<void> chooseCoverClass(List<Map<String, dynamic>> classes) async {
    final picked = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Which class are you covering?'),
        children: [
          for (final c in classes)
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
    if (picked != null) {
      setState(() => coverClassId = picked);
      reload();
    }
  }

  Widget needsClass(String title) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            "You don't have a class this Sunday.\n"
            "Go to Home to pick the class you're covering.",
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load. Check your internet.'),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: reload, child: const Text('Retry')),
                ],
              ),
            ),
          );
        }
        // Keeps showing the tabs while a refresh happens in the background
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data!;
        final profile = data['profile'] as Map<String, dynamic>?;
        final sunday = data['sunday'] as DateTime;
        final classes = data['classes'] as List<Map<String, dynamic>>;
        final classId = data['classId'] as int?;
        final assignedClassId = data['assignedClassId'] as int?;
        final className = data['className'] as String?;
        final isCover = data['isCover'] as bool;
        final lesson = data['lesson'] as Map<String, dynamic>?;
        final myRequest = data['myRequest'] as Map<String, dynamic>?;
        final notices = data['notices'] as List<AppNotice>;

        // "I can't make it" only makes sense for your own class
        final absenceCard = (assignedClassId != null && !isCover)
            ? AbsenceCard(
                key: ValueKey(
                  'absence-${myRequest?['id']}-${myRequest?['status']}',
                ),
                request: myRequest,
                substituteName: data['substituteName'] as String?,
                classId: assignedClassId,
                className: className ?? '',
                sunday: sunday,
                onChanged: reload,
              )
            : null;

        return Scaffold(
          body: IndexedStack(
            index: tab,
            children: [
              TeacherHomeTab(
                name: AuthService.firstName(profile),
                sunday: sunday,
                classId: classId,
                className: className,
                isCover: isCover,
                pickedCover: coverClassId != null,
                lesson: lesson,
                onRefresh: () async => reload(),
                onChooseCover: () => chooseCoverClass(classes),
                onClearCover: () {
                  setState(() => coverClassId = null);
                  reload();
                },
                onGoTo: (i) => setState(() => tab = i),
                notices: notices,
                absenceCard: absenceCard,
                events: data['events'] as List<Map<String, dynamic>>,
              ),
              classId == null
                  ? needsClass('Register')
                  : RegisterScreen(
                      key: ValueKey('register-$classId'),
                      classId: classId,
                      className: className ?? '',
                      sunday: sunday,
                    ),
              classId == null
                  ? needsClass('Finish & submit')
                  : SubmitScreen(
                      key: ValueKey('submit-$classId-$isCover'),
                      classId: classId,
                      className: className ?? '',
                      sunday: sunday,
                      isCover: isCover,
                      presetCoveredFor: data['presetCoveredFor'] as String?,
                    ),
              MyYearTab(key: ValueKey('my-year-$myYearVersion')),
              ProfileTab(profile: profile, onChanged: reload),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() {
              tab = i;
              if (i == 3) myYearVersion++;
            }),
            backgroundColor: AppColors.surface,
            surfaceTintColor: Colors.transparent,
            indicatorColor: AppColors.navy.withValues(alpha: 0.15),
            elevation: 0,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.checklist_outlined),
                selectedIcon: Icon(Icons.checklist),
                label: 'Register',
              ),
              NavigationDestination(
                icon: Icon(Icons.send_outlined),
                selectedIcon: Icon(Icons.send),
                label: 'Submit',
              ),
              NavigationDestination(
                icon: Icon(Icons.insights_outlined),
                selectedIcon: Icon(Icons.insights),
                label: 'My year',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}
