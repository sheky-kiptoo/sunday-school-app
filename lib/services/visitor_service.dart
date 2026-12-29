import 'package:supabase_flutter/supabase_flutter.dart';

class VisitorService {
  static SupabaseClient get _db => Supabase.instance.client;

  // "Mary Wanjiku" becomes first name Mary + initial W.
  // Only these two are ever stored, never a full surname.
  static List<Map<String, String?>> parseNames(String text) {
    final result = <Map<String, String?>>[];
    final seen = <String>{};
    for (final raw in text.split('\n')) {
      // remove list numbers or bullets such as "1." or "- "
      final line = raw.replaceFirst(RegExp(r'^[\d\s.\-•*)]+'), '').trim();
      if (line.isEmpty) continue;
      final words = line.split(RegExp(r'\s+'));
      final first = words.first[0].toUpperCase() + words.first.substring(1);
      String? initial;
      if (words.length > 1) {
        final last = words.last.replaceAll('.', '');
        if (last.isNotEmpty) initial = last[0].toUpperCase();
      }
      final key = '${first.toLowerCase()}|${(initial ?? '').toLowerCase()}';
      if (seen.add(key)) result.add({'first': first, 'initial': initial});
    }
    return result;
  }

  // Adds regular members to a class and skips anyone already there
  static Future<Map<String, int>> addChildren(int classId, String text) async {
    final parsed = parseNames(text);
    if (parsed.isEmpty) return {'added': 0, 'skipped': 0};

    final existing = await _db
        .from('students')
        .select('first_name, last_initial')
        .eq('class_id', classId);
    final have = <String>{
      for (final s in existing)
        '${(s['first_name'] as String).toLowerCase()}|'
            '${((s['last_initial'] as String?) ?? '').toLowerCase()}',
    };

    final rows = <Map<String, dynamic>>[];
    for (final p in parsed) {
      final key =
          '${p['first']!.toLowerCase()}|${(p['initial'] ?? '').toLowerCase()}';
      if (have.contains(key)) continue;
      rows.add({
        'first_name': p['first'],
        'last_initial': p['initial'],
        'class_id': classId,
        'is_visitor': false,
      });
    }
    if (rows.isNotEmpty) await _db.from('students').insert(rows);
    return {'added': rows.length, 'skipped': parsed.length - rows.length};
  }

  static Future<List<Map<String, dynamic>>> allChildren() async {
    final rows = await _db
        .from('students')
        .select('id, first_name, last_initial, class_id, is_visitor')
        .order('first_name');
    return List<Map<String, dynamic>>.from(rows);
  }

  // .select() at the end returns the changed rows. If none came back, the
  // database refused, so we raise an error instead of claiming it worked.
  static Future<void> makeMember(String id) async {
    final rows = await _db
        .from('students')
        .update({'is_visitor': false})
        .eq('id', id)
        .select();
    if (rows.isEmpty) throw Exception('Not allowed');
  }

  static Future<void> moveToClass(String id, int classId) async {
    final rows = await _db
        .from('students')
        .update({'class_id': classId})
        .eq('id', id)
        .select();
    if (rows.isEmpty) throw Exception('Not allowed');
  }

  // Every Sunday when a register was taken (the report function is admin-only)
  static Future<List<String>> _heldSundays() async {
    final rows = await _db.rpc('report_attendance', params: {
      'from_date': '2024-01-01',
      'to_date': '2100-12-31',
    });
    final dates = <String>{
      for (final r in rows as List) r['service_date'] as String,
    }.toList()
      ..sort();
    return dates;
  }

  static String statusOf(int attended, int held, int missedInARow) {
    if (attended == 0) return 'none'; // added, but never marked present
    if (attended == 1 && held <= 1) return 'new';
    if (attended == 1) return 'stopped'; // came once, has not been back
    if (missedInARow >= 3) return 'lapsed'; // used to come, not seen lately
    if (attended >= 3) return 'ready';
    return 'returning';
  }

  // Every visitor, with how often they have come since their first visit
  static Future<List<Map<String, dynamic>>> visitors() async {
    final people = await _db
        .from('students')
        .select(
          'id, first_name, last_initial, class_id, first_visit_date, classes(name)',
        )
        .eq('is_visitor', true)
        .order('first_visit_date', ascending: false);
    if (people.isEmpty) return [];

    final held = await _heldSundays();
    final presentRows = await _db
        .from('student_attendance')
        .select('student_id, service_date, students!inner(is_visitor)')
        .eq('students.is_visitor', true)
        .eq('present', true);

    // student id -> the dates they were present
    final presentOn = <String, Set<String>>{};
    for (final r in presentRows) {
      presentOn
          .putIfAbsent(r['student_id'] as String, () => <String>{})
          .add(r['service_date'] as String);
    }

    final result = <Map<String, dynamic>>[];
    for (final p in people) {
      final first = p['first_visit_date'] as String;
      final since = [
        for (final d in held)
          if (d.compareTo(first) >= 0) d,
      ];
      final mine = presentOn[p['id'] as String] ?? <String>{};
      final flags = [for (final d in since) mine.contains(d)];
      final attended = flags.where((f) => f).length;

      var missed = 0;
      for (var i = flags.length - 1; i >= 0 && !flags[i]; i--) {
        missed++;
      }

      result.add({
        ...p,
        'flags': flags,
        'attended': attended,
        'held': since.length,
        'missed': missed,
        'status': statusOf(attended, since.length, missed),
      });
    }
    return result;
  }
}