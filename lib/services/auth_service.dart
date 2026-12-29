import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  static SupabaseClient get _db => Supabase.instance.client;

  // The logged-in user's role ('teacher' or 'admin')
  static Future<String?> fetchRole() async {
    final profile = await fetchProfile();
    return profile?['role'] as String?;
  }

  // The logged-in user's profile row: full_name and role
  static Future<Map<String, dynamic>?> fetchProfile() async {
    final user = _db.auth.currentUser;
    if (user == null) return null;
    return await _db
        .from('profiles')
        .select('full_name, role')
        .eq('id', user.id)
        .maybeSingle();
  }

  // First word of the name, or null if no name is set yet
  static String? firstName(Map<String, dynamic>? profile) {
    final full = ((profile?['full_name'] as String?) ?? '').trim();
    if (full.isEmpty) return null;
    return full.split(' ').first;
  }

  static Future<void> updateName(String name) async {
    final user = _db.auth.currentUser!;
    await _db.from('profiles').update({'full_name': name}).eq('id', user.id);
  }

  static Future<void> signOut() => _db.auth.signOut();
}
