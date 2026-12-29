import 'package:supabase_flutter/supabase_flutter.dart';

import 'sunday_service.dart';

class AdminService {
  static SupabaseClient get _db => Supabase.instance.client;

  // The most recent Sunday on or before today.
  // Dart weekdays run Monday = 1 ... Sunday = 7, so Sunday % 7 = 0.
  static DateTime latestSunday() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - (now.weekday % 7));
  }

  // 1250 -> "KSh 1,250"
  static String money(double v) {
    final text = v == v.roundToDouble()
        ? v.toInt().toString()
        : v.toStringAsFixed(2);
    final parts = text.split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (m) => ',',
    );
    return 'KSh ${parts.length > 1 ? '$whole.${parts[1]}' : whole}';
  }

  // One summary per class for a given Sunday
  static Future<List<Map<String, dynamic>>> overview(DateTime sunday) async {
    final date = SundayService.dbDate(sunday);

    final classes = await _db.from('classes').select('id, name').order('id');
    final attendance = await _db
        .from('student_attendance')
        .select('present, students(class_id, is_visitor)')
        .eq('service_date', date);
    final offerings = await _db
        .from('offerings')
        .select('class_id, amount')
        .eq('service_date', date);
    final taught = await _db
        .from('teacher_attendance')
        .select('teacher_id, class_id, is_substitute, covered_for')
        .eq('service_date', date);
    final people = await _db.from('profiles').select('id, full_name');

    // id -> name, so we can show names instead of ids
    final names = <String, String>{};
    for (final p in people) {
      final name = p['full_name'] as String;
      names[p['id'] as String] = name.isEmpty ? 'Unnamed teacher' : name;
    }

    final summary = <Map<String, dynamic>>[];
    for (final c in classes) {
      final id = c['id'] as int;

      var present = 0;
      var absent = 0;
      var visitors = 0;
      for (final a in attendance) {
        final s = a['students'] as Map<String, dynamic>?;
        if (s == null || s['class_id'] != id) continue;
        if (a['present'] == true) {
          present++;
          if (s['is_visitor'] == true) visitors++;
        } else {
          absent++;
        }
      }

      double offering = 0;
      var hasOffering = false;
      for (final o in offerings) {
        if (o['class_id'] == id) {
          offering += (o['amount'] as num).toDouble();
          hasOffering = true;
        }
      }

      final teachers = <Map<String, dynamic>>[];
      for (final t in taught) {
        if (t['class_id'] != id) continue;
        final covered = t['covered_for'] as String?;
        teachers.add({
          'name': names[t['teacher_id']] ?? 'Unknown teacher',
          'substitute': t['is_substitute'] == true,
          'coveredFor': covered == null ? null : names[covered],
        });
      }

      summary.add({
        'name': c['name'],
        'present': present,
        'absent': absent,
        'visitors': visitors,
        'offering': offering,
        'hasOffering': hasOffering,
        'teachers': teachers,
      });
    }
    return summary;
  }

  // ---------- Lessons ----------

  static Future<List<Map<String, dynamic>>> lessons() async {
    final rows = await _db
        .from('lessons')
        .select('*, classes(name)')
        .order('service_date', ascending: false)
        .order('class_id');
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<List<Map<String, dynamic>>> classesWithAges() async {
    final rows = await _db.from('classes').select().order('id');
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<void> approveLesson(String id) async {
    await _db
        .from('lessons')
        .update({'status': 'approved', 'approved_by': _db.auth.currentUser!.id})
        .eq('id', id);
  }

  // id == null creates a new lesson; otherwise updates that lesson
  static Future<void> saveLesson({
    String? id,
    required DateTime date,
    required int classId,
    required String title,
    String? scripture,
    String? memoryVerse,
    required String content,
    String? kidsSummary,
    String? puzzleWords,
    String? videoUrl,
    required bool approved,
  }) async {
    final userId = _db.auth.currentUser!.id;
    final data = {
      'service_date': SundayService.dbDate(date),
      'class_id': classId,
      'title': title,
      'scripture': scripture,
      'memory_verse': memoryVerse,
      'content': content,
      'kids_summary': kidsSummary,
      'puzzle_words': puzzleWords,
      'video_url': videoUrl,
      'status': approved ? 'approved' : 'draft',
      'approved_by': approved ? userId : null,
    };
    if (id == null) {
      await _db.from('lessons').insert({...data, 'created_by': userId});
    } else {
      await _db.from('lessons').update(data).eq('id', id);
    }
  }

  static Future<void> approveAllDrafts() async {
    await _db
        .from('lessons')
        .update({'status': 'approved', 'approved_by': _db.auth.currentUser!.id})
        .eq('status', 'draft');
  }

  static Future<Map<String, String>> nameMap() async {
    final rows = await _db.from('profiles').select('id, full_name');
    final names = <String, String>{};
    for (final p in rows) {
      final name = (p['full_name'] as String).trim();
      names[p['id'] as String] = name.isEmpty ? 'Unnamed teacher' : name;
    }
    return names;
  }

  static Future<int> openRequestCount() async {
    final today = SundayService.dbDate(DateTime.now());
    final rows = await _db
        .from('absence_requests')
        .select('id')
        .eq('status', 'open')
        .gte('service_date', today);
    return (rows as List).length;
  }

  static Future<List<Map<String, dynamic>>> absenceRequests() async {
    final today = SundayService.dbDate(DateTime.now());
    final rows = await _db
        .from('absence_requests')
        .select('*, classes(name)')
        .gte('service_date', today)
        .order('service_date')
        .order('created_at');
    return List<Map<String, dynamic>>.from(rows);
  }

  // Everyone with a name except the teacher who can't make it.
  // Teachers with no class that month are listed first.
  static Future<List<Map<String, dynamic>>> substituteCandidates(
    DateTime date,
    String exceptId,
  ) async {
    final month = SundayService.dbDate(DateTime(date.year, date.month, 1));
    final people = await _db
        .from('profiles')
        .select('id, full_name')
        .neq('full_name', '')
        .neq('id', exceptId)
        .order('full_name');
    final assigned = await _db
        .from('teacher_assignments')
        .select('teacher_id, classes(name)')
        .eq('month', month);

    final busy = <String, String>{};
    for (final a in assigned) {
      busy[a['teacher_id'] as String] =
          (a['classes']?['name'] as String?) ?? '';
    }
    final list = <Map<String, dynamic>>[
      for (final p in people)
        {
          'id': p['id'],
          'name': p['full_name'],
          'busy': busy[p['id'] as String],
        },
    ];
    return [
      ...list.where((c) => c['busy'] == null),
      ...list.where((c) => c['busy'] != null),
    ];
  }

  // substituteId == null removes the substitute and reopens the request
  static Future<void> assignSubstitute(
    String requestId,
    String? substituteId,
  ) async {
    await _db
        .from('absence_requests')
        .update({
          'substitute_id': substituteId,
          'status': substituteId == null ? 'open' : 'covered',
        })
        .eq('id', requestId);
  }

  // ---------- Roster ----------

  static Future<List<Map<String, dynamic>>> allTeachers() async {
    final rows = await _db
        .from('profiles')
        .select('id, full_name')
        .neq('full_name', '')
        .order('full_name');
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<List<Map<String, dynamic>>> assignmentsFor(
    DateTime month,
  ) async {
    final rows = await _db
        .from('teacher_assignments')
        .select('teacher_id, class_id')
        .eq(
          'month',
          SundayService.dbDate(DateTime(month.year, month.month, 1)),
        );
    return List<Map<String, dynamic>>.from(rows);
  }

  // teacherId == null clears the class for that month
  static Future<void> setRoster({
    required DateTime month,
    required int classId,
    String? teacherId,
  }) async {
    final m = SundayService.dbDate(DateTime(month.year, month.month, 1));
    if (teacherId == null) {
      await _db
          .from('teacher_assignments')
          .delete()
          .eq('class_id', classId)
          .eq('month', m);
      return;
    }
    // Save the new assignment first, then remove anyone else in that class
    await _db.from('teacher_assignments').upsert({
      'teacher_id': teacherId,
      'class_id': classId,
      'month': m,
    }, onConflict: 'teacher_id,month');
    await _db
        .from('teacher_assignments')
        .delete()
        .eq('class_id', classId)
        .eq('month', m)
        .neq('teacher_id', teacherId);
  }
}