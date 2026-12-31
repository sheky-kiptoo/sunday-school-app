import 'package:supabase_flutter/supabase_flutter.dart';

class SundayService {
  static SupabaseClient get _db => Supabase.instance.client;

  // Today if it's Sunday, otherwise the next Sunday.
  // In Dart, Monday = 1 ... Sunday = 7.
  static DateTime thisSunday() {
    final now = DateTime.now();
    final daysUntilSunday = (7 - now.weekday) % 7;
    return DateTime(now.year, now.month, now.day + daysUntilSunday);
  }

  // Dates are stored in the database as 2026-12-13
  static String dbDate(DateTime d) {
    final month = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$month-$day';
  }

  static String prettyDate(DateTime d) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return 'Sunday, ${d.day} ${months[d.month - 1]} ${d.year}';
  }

  // The logged-in teacher's class for the month of the given Sunday
  static Future<Map<String, dynamic>?> myAssignment(DateTime sunday) async {
    final user = _db.auth.currentUser;
    if (user == null) return null;
    final firstOfMonth = DateTime(sunday.year, sunday.month, 1);
    return await _db
        .from('teacher_assignments')
        .select('class_id, classes(name)')
        .eq('teacher_id', user.id)
        .eq('month', dbDate(firstOfMonth))
        .maybeSingle();
  }

  // Teachers can only ever receive approved lessons (the database enforces it)
  static Future<Map<String, dynamic>?> approvedLesson(
    int classId,
    DateTime sunday,
  ) async {
    return await _db
        .from('lessons')
        .select()
        .eq('class_id', classId)
        .eq('service_date', dbDate(sunday))
        .eq('status', 'approved')
        .maybeSingle();
  }

  // All children registered in a class
  static Future<List<Map<String, dynamic>>> studentsInClass(int classId) async {
    final rows = await _db
        .from('students')
        .select()
        .eq('class_id', classId)
        .order('first_name');
    return List<Map<String, dynamic>>.from(rows);
  }

  // Marks already saved for this Sunday, so reopening the register shows them
  static Future<Map<String, bool>> savedAttendance(
    List<String> studentIds,
    DateTime sunday,
  ) async {
    if (studentIds.isEmpty) return {};
    final rows = await _db
        .from('student_attendance')
        .select('student_id, present')
        .eq('service_date', dbDate(sunday))
        .inFilter('student_id', studentIds);
    return {
      for (final r in rows) r['student_id'] as String: r['present'] as bool,
    };
  }

  static Future<Map<String, dynamic>> addVisitor({
    required String firstName,
    String? lastInitial,
    required int classId,
  }) async {
    return await _db
        .from('students')
        .insert({
          'first_name': firstName,
          'last_initial': lastInitial,
          'class_id': classId,
          'is_visitor': true,
        })
        .select()
        .single();
  }

  static Future<List<Map<String, dynamic>>> allClasses() async {
    final rows = await _db.from('classes').select('id, name').order('id');
    return List<Map<String, dynamic>>.from(rows);
  }

  // Names of the other teachers (for "who are you covering for?")
  static Future<List<Map<String, dynamic>>> otherTeachers() async {
    final rows = await _db.rpc('teacher_names');
    return List<Map<String, dynamic>>.from(rows as List);
  }

  static Future<Map<String, dynamic>?> myOffering(
    int classId,
    DateTime sunday,
  ) async {
    return await _db
        .from('offerings')
        .select()
        .eq('class_id', classId)
        .eq('service_date', dbDate(sunday))
        .maybeSingle();
  }

  static Future<Map<String, dynamic>?> myFeedback(DateTime sunday) async {
    final userId = _db.auth.currentUser!.id;
    return await _db
        .from('lesson_feedback')
        .select()
        .eq('teacher_id', userId)
        .eq('service_date', dbDate(sunday))
        .maybeSingle();
  }

  static Future<Map<String, dynamic>?> myTeachingRecord(DateTime sunday) async {
    final userId = _db.auth.currentUser!.id;
    return await _db
        .from('teacher_attendance')
        .select()
        .eq('teacher_id', userId)
        .eq('service_date', dbDate(sunday))
        .maybeSingle();
  }

  // Saves offering, feedback and the teacher's own attendance.
  // Attendance is saved last, so "taught today" is only recorded if the
  // other two saved successfully.
  static Future<void> submitSunday({
    required DateTime sunday,
    required int classId,
    required double offering,
    String? progress,
    String? disturbances,
    String? notes,
    required bool isSubstitute,
    String? coveredFor,
  }) async {
    final userId = _db.auth.currentUser!.id;
    final date = dbDate(sunday);

    await _db.from('offerings').upsert({
      'class_id': classId,
      'service_date': date,
      'amount': offering,
      'entered_by': userId,
    }, onConflict: 'class_id,service_date');

    await _db.from('lesson_feedback').upsert({
      'class_id': classId,
      'service_date': date,
      'teacher_id': userId,
      'progress': progress,
      'disturbances': disturbances,
      'notes': notes,
    }, onConflict: 'teacher_id,service_date');

    await _db.from('teacher_attendance').upsert({
      'teacher_id': userId,
      'class_id': classId,
      'service_date': date,
      'is_substitute': isSubstitute,
      'covered_for': isSubstitute ? coveredFor : null,
    }, onConflict: 'teacher_id,service_date');
  }

  // upsert = insert new rows, or update the row if it already exists
  static Future<void> saveAttendance(
    DateTime sunday,
    Map<String, bool> marks,
  ) async {
    final userId = _db.auth.currentUser!.id;
    final rows = marks.entries
        .map(
          (e) => {
            'student_id': e.key,
            'service_date': dbDate(sunday),
            'present': e.value,
            'marked_by': userId,
          },
        )
        .toList();
    await _db
        .from('student_attendance')
        .upsert(rows, onConflict: 'student_id,service_date');
  }

  static String monthYear(DateTime d) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[d.month - 1]} ${d.year}';
  }

  // My own "I can't make it" request for this Sunday
  static Future<Map<String, dynamic>?> myAbsenceRequest(DateTime sunday) async {
    final userId = _db.auth.currentUser!.id;
    return await _db
        .from('absence_requests')
        .select()
        .eq('teacher_id', userId)
        .eq('service_date', dbDate(sunday))
        .limit(1)
        .maybeSingle();
  }

  // A request where an admin chose ME as the substitute
  static Future<Map<String, dynamic>?> coverRequestForMe(
    DateTime sunday,
  ) async {
    final userId = _db.auth.currentUser!.id;
    return await _db
        .from('absence_requests')
        .select()
        .eq('substitute_id', userId)
        .eq('status', 'covered')
        .eq('service_date', dbDate(sunday))
        .limit(1)
        .maybeSingle();
  }

  static Future<void> requestAbsence({
    required int classId,
    required DateTime sunday,
    String? reason,
  }) async {
    final userId = _db.auth.currentUser!.id;
    await _db.from('absence_requests').insert({
      'teacher_id': userId,
      'class_id': classId,
      'service_date': dbDate(sunday),
      'reason': reason,
    });
  }

  static Future<void> cancelAbsenceRequest(String id) async {
    await _db.from('absence_requests').delete().eq('id', id);
  }
    // This Sunday's approved colouring page for a class (or one for every class)
  static Future<Map<String, dynamic>?> colouringFor(
    int classId,
    DateTime sunday,
  ) async {
    return await _db
        .from('coloring_pages')
        .select()
        .eq('status', 'approved')
        .eq('service_date', dbDate(sunday))
        .or('class_id.is.null,class_id.eq.$classId')
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
  }
}
