import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';

class PeopleException implements Exception {
  final String message;

  PeopleException(this.message);
}

class PeopleService {
  static SupabaseClient get _db => Supabase.instance.client;

  // Only admins can read other people's profiles (the database enforces it)
  static Future<List<Map<String, dynamic>>> everyone() async {
    final rows = await _db
        .from('profiles')
        .select('id, full_name, email, role')
        .order('full_name');
    return List<Map<String, dynamic>>.from(rows);
  }

  // Easy to read out loud: no i, l, o, 0 or 1. Looks like "kmbtr-482".
  static String generatePassword() {
    const letters = 'abcdefghjkmnpqrstuvwxyz';
    const digits = '23456789';
    final random = Random.secure();
    String pick(String chars) => chars[random.nextInt(chars.length)];
    final word = List.generate(5, (_) => pick(letters)).join();
    final number = List.generate(3, (_) => pick(digits)).join();
    return '$word-$number';
  }

  static Future<void> _call(Map<String, dynamic> body) async {
    try {
      await _db.functions.invoke('manage-people', body: body);
    } on FunctionException catch (e) {
      final details = e.details;
      if (details is Map && details['error'] is String) {
        throw PeopleException(details['error'] as String);
      }
      if (e.status == 401) {
        throw PeopleException('Please sign out, sign in again and retry.');
      }
      if (e.status == 404) {
        throw PeopleException('The server function is not set up yet.');
      }
      throw PeopleException('The server could not do that. Please try again.');
    }
  }

  static Future<void> createPerson({
    required String fullName,
    required String email,
    required String password,
    required bool admin,
  }) {
    return _call({
      'action': 'create',
      'full_name': fullName,
      'email': email,
      'password': password,
      'role': admin ? 'admin' : 'teacher',
    });
  }

  static Future<void> resetPassword(String userId, String password) {
    return _call({
      'action': 'reset_password',
      'user_id': userId,
      'password': password,
    });
  }

  static Future<void> setRole(String userId, bool admin) {
    return _call({
      'action': 'set_role',
      'user_id': userId,
      'role': admin ? 'admin' : 'teacher',
    });
  }
}