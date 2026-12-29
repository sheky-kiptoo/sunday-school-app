import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class KidsGroup {
  final int id;
  final String name;
  final String ages;
  final String emoji;

  const KidsGroup({
    required this.id,
    required this.name,
    required this.ages,
    required this.emoji,
  });
}

class KidsService {
  static SupabaseClient get _db => Supabase.instance.client;

  // Children are not logged in, so they cannot read the classes table.
  // These match the ids created when the classes were set up.
  static const groups = [
    KidsGroup(id: 1, name: 'Champions 1', ages: 'Under 6 years', emoji: '🐣'),
    KidsGroup(id: 2, name: 'Champions 2', ages: '6 to 9 years', emoji: '🌟'),
    KidsGroup(id: 3, name: 'Champions 3', ages: '10 to 13 years', emoji: '🚀'),
  ];

  static Future<List<Map<String, dynamic>>> lessons(int classId) async {
    final rows = await _db.rpc('kids_lessons', params: {'p_class_id': classId});
    return List<Map<String, dynamic>>.from(rows as List);
  }

  static Future<List<Map<String, dynamic>>> events() async {
    final rows = await _db.rpc('kids_events');
    return List<Map<String, dynamic>>.from(rows as List);
  }

  // Only ordinary web links are ever opened
  static Future<bool> openLink(String link) async {
    final uri = Uri.tryParse(link.trim());
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return false;
    }
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}