import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import 'welcome_screen.dart';
import 'teacher_home.dart';
import 'admin_home.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    // Not logged in: show the welcome screen
    if (Supabase.instance.client.auth.currentSession == null) {
      return const WelcomeScreen();
    }
    // Logged in: find the role, then show the right home screen
    return FutureBuilder<String?>(
      future: AuthService.fetchRole(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data == 'admin') return const AdminHome();
        if (snapshot.data == 'teacher') return const TeacherHome();
        return const WelcomeScreen();
      },
    );
  }
}
