import 'package:supabase_flutter/supabase_flutter.dart';

class ReportService {
  static SupabaseClient get _db => Supabase.instance.client;

  static const monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String shortDate(DateTime d) => '${d.day} ${monthNames[d.month - 1]}';

  // 12500 -> "12,500"
  static String number(num v) {
    final text = v == v.roundToDouble()
        ? v.toInt().toString()
        : v.toStringAsFixed(2);
    final parts = text.split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (m) => ',',
    );
    return parts.length > 1 ? '$whole.${parts[1]}' : whole;
  }

  // One row per Sunday per class: present, absent, visitors
  static Future<List<Map<String, dynamic>>> attendance(int year) async {
    final rows = await _db.rpc(
      'report_attendance',
      params: {'from_date': '$year-01-01', 'to_date': '$year-12-31'},
    );
    return List<Map<String, dynamic>>.from(rows as List);
  }

  static Future<List<Map<String, dynamic>>> offerings(int year) async {
    final rows = await _db
        .from('offerings')
        .select('class_id, service_date, amount')
        .gte('service_date', '$year-01-01')
        .lte('service_date', '$year-12-31')
        .order('service_date');
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<List<Map<String, dynamic>>> teacherRecords(int year) async {
    final rows = await _db
        .from('teacher_attendance')
        .select('teacher_id, class_id, service_date, is_substitute')
        .gte('service_date', '$year-01-01')
        .lte('service_date', '$year-12-31')
        .order('service_date');
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<List<Map<String, dynamic>>> assignments(int year) async {
    final rows = await _db
        .from('teacher_assignments')
        .select('teacher_id, class_id, month')
        .gte('month', '$year-01-01')
        .lte('month', '$year-12-31');
    return List<Map<String, dynamic>>.from(rows);
  }

  // The logged-in teacher's own records (the filter matters for admins,
  // who are allowed to read everyone's)
  static Future<List<Map<String, dynamic>>> myRecords(int year) async {
    final userId = _db.auth.currentUser!.id;
    final rows = await _db
        .from('teacher_attendance')
        .select('class_id, service_date, is_substitute')
        .eq('teacher_id', userId)
        .gte('service_date', '$year-01-01')
        .lte('service_date', '$year-12-31')
        .order('service_date');
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<List<Map<String, dynamic>>> myAssignments(int year) async {
    final userId = _db.auth.currentUser!.id;
    final rows = await _db
        .from('teacher_assignments')
        .select('class_id, month')
        .eq('teacher_id', userId)
        .gte('month', '$year-01-01')
        .lte('month', '$year-12-31');
    return List<Map<String, dynamic>>.from(rows);
  }
}
