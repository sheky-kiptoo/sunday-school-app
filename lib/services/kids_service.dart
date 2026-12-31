import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class KidsGroup {
  final int id;
  final String name;
  final String ages;
  final String emoji;
  final Color color;

  const KidsGroup({
    required this.id,
    required this.name,
    required this.ages,
    required this.emoji,
    required this.color,
  });

  // White text on dark colours, dark text on light ones
  Color get onColor =>
      ThemeData.estimateBrightnessForColor(color) == Brightness.dark
      ? Colors.white
      : const Color(0xFF263238);
}

class KidsVideo {
  final String title;
  final String url;

  const KidsVideo(this.title, this.url);
}

class KidsService {
  static SupabaseClient get _db => Supabase.instance.client;

  // Children are not logged in, so they cannot read the classes table.
  // These match the ids created when the classes were set up.
  static const groups = [
    KidsGroup(
      id: 1,
      name: 'Champions 1',
      ages: 'Under 6 years',
      emoji: '🐣',
      color: Color(0xFFF2A516),
    ),
    KidsGroup(
      id: 2,
      name: 'Champions 2',
      ages: '6 to 9 years',
      emoji: '🌟',
      color: Color(0xFF1F8A5F),
    ),
    KidsGroup(
      id: 3,
      name: 'Champions 3',
      ages: '10 to 13 years',
      emoji: '🚀',
      color: Color(0xFF3D73D1),
    ),
  ];

  static Future<List<Map<String, dynamic>>> lessons(int classId) async {
    final rows = await _db.rpc('kids_lessons', params: {'p_class_id': classId});
    return List<Map<String, dynamic>>.from(rows as List);
  }

  static Future<List<Map<String, dynamic>>> events() async {
    final rows = await _db.rpc('kids_events');
    return List<Map<String, dynamic>>.from(rows as List);
  }

  static Future<List<Map<String, dynamic>>> coloring(int classId) async {
    final rows = await _db.rpc(
      'kids_coloring',
      params: {'p_class_id': classId},
    );
    return List<Map<String, dynamic>>.from(rows as List);
  }

  static String pictureUrl(String path) =>
      _db.storage.from('coloring').getPublicUrl(path);

  // Same picture, but the browser saves it instead of just showing it
  static String pictureDownloadUrl(String path, String title) {
    final ext = path.contains('.') ? path.split('.').last : 'png';
    final cleaned = title
        .replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '')
        .trim()
        .replaceAll(' ', '_');
    final name = '${cleaned.isEmpty ? 'colouring_page' : cleaned}.$ext';
    return '${pictureUrl(path)}?download=${Uri.encodeQueryComponent(name)}';
  }

  // One per line: "Title | link". A line with only a link works too.
  static List<KidsVideo> parseVideos(String raw) {
    final list = <KidsVideo>[];
    for (final line in raw.split('\n')) {
      final text = line.trim();
      if (text.isEmpty) continue;
      var title = '';
      var link = text;
      final bar = text.lastIndexOf('|');
      if (bar != -1) {
        title = text.substring(0, bar).trim();
        link = text.substring(bar + 1).trim();
      }
      if (!link.startsWith('http')) continue;
      list.add(
        KidsVideo(title.isEmpty ? 'Watch ${list.length + 1}' : title, link),
      );
    }
    return list;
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
