import 'dart:typed_data';

import 'package:sunday_school_app/services/sunday_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ColouringService {
  static SupabaseClient get _db => Supabase.instance.client;
  static const maxBytes =
      3 * 1024 * 1024; // matches the 3 MB limit in the bucket

  static String url(String path) =>
      _db.storage.from('coloring').getPublicUrl(path);

  static Future<List<Map<String, dynamic>>> all() async {
    final rows = await _db
        .from('coloring_pages')
        .select()
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  // classId == null means every age group
  static Future<void> add({
    required String title,
    int? classId,
    DateTime? serviceDate,
    required Uint8List bytes,
    required String ext,
    required String mime,
    required bool approved,
  }) async {
    final userId = _db.auth.currentUser!.id;
    final path = '${DateTime.now().millisecondsSinceEpoch}.$ext';

    await _db.storage
        .from('coloring')
        .uploadBinary(path, bytes, fileOptions: FileOptions(contentType: mime));
    try {
      await _db.from('coloring_pages').insert({
        'title': title,
        'class_id': classId,
        'service_date': serviceDate == null
            ? null
            : SundayService.dbDate(serviceDate),
        'image_path': path,
        'status': approved ? 'approved' : 'draft',
        'created_by': userId,
        'approved_by': approved ? userId : null,
      });
    } catch (e) {
      // Do not leave an orphan picture behind if the record could not be saved
      await _db.storage.from('coloring').remove([path]);
      rethrow;
    }
  }

  static Future<void> approve(String id) async {
    final rows = await _db
        .from('coloring_pages')
        .update({'status': 'approved', 'approved_by': _db.auth.currentUser!.id})
        .eq('id', id)
        .select();
    if (rows.isEmpty) throw Exception('Not allowed');
  }

  static Future<void> delete(String id, String path) async {
    await _db.from('coloring_pages').delete().eq('id', id);
    await _db.storage.from('coloring').remove([path]);
  }
}
