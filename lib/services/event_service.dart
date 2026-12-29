import 'package:supabase_flutter/supabase_flutter.dart';

import 'sunday_service.dart';

class EventService {
  static SupabaseClient get _db => Supabase.instance.client;

  // Approved events from today on (what teachers see)
  static Future<List<Map<String, dynamic>>> upcoming({int limit = 5}) async {
    final today = SundayService.dbDate(DateTime.now());
    final rows = await _db
        .from('events')
        .select()
        .eq('status', 'approved')
        .gte('event_date', today)
        .order('event_date')
        .limit(limit);
    return List<Map<String, dynamic>>.from(rows);
  }

  // Everything, drafts included (admins only; the database enforces it)
  static Future<List<Map<String, dynamic>>> all() async {
    final rows = await _db.from('events').select().order('event_date');
    return List<Map<String, dynamic>>.from(rows);
  }

  // id == null creates a new event; otherwise updates that one
  static Future<void> save({
    String? id,
    required String title,
    required DateTime date,
    String? time,
    String? location,
    String? description,
    required String audience,
    required bool approved,
  }) async {
    final userId = _db.auth.currentUser!.id;
    final data = {
      'title': title,
      'event_date': SundayService.dbDate(date),
      'event_time': time,
      'location': location,
      'description': description,
      'audience': audience,
      'status': approved ? 'approved' : 'draft',
      'approved_by': approved ? userId : null,
    };
    if (id == null) {
      await _db.from('events').insert({...data, 'created_by': userId});
    } else {
      await _db.from('events').update(data).eq('id', id);
    }
  }

  static Future<void> approve(String id) async {
    await _db
        .from('events')
        .update({'status': 'approved', 'approved_by': _db.auth.currentUser!.id})
        .eq('id', id);
  }

  static Future<void> delete(String id) async {
    await _db.from('events').delete().eq('id', id);
  }
}
