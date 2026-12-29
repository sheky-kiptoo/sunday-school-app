import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme.dart';
import 'kids_home.dart';
import 'login_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  Widget roleTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color background,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: textColor, size: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 13,
                          color: textColor.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios, size: 16, color: textColor),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircleAvatar(
                      radius: 38,
                      backgroundColor: AppColors.field,
                      child: Icon(
                        Icons.menu_book,
                        size: 40,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Sunday School',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Who is joining us today?',
                      style: TextStyle(fontSize: 16, color: Colors.black54),
                    ),
                    const SizedBox(height: 24),
                    roleTile(
                      icon: Icons.school,
                      title: 'Teacher',
                      subtitle: 'Lessons, register and offering',
                      background: AppColors.navy,
                      textColor: AppColors.background,
                      onTap: () =>
                          Get.to(() => const LoginScreen(role: 'Teacher')),
                    ),
                    roleTile(
                      icon: Icons.admin_panel_settings,
                      title: 'Admin',
                      subtitle: 'Reports and approvals',
                      background: AppColors.field,
                      textColor: AppColors.navy,
                      onTap: () =>
                          Get.to(() => const LoginScreen(role: 'Admin')),
                    ),
                    roleTile(
                      icon: Icons.child_care,
                      title: 'Children',
                      subtitle: 'Lessons, songs and games',
                      background: AppColors.gold.withValues(alpha: 0.22),
                      textColor: AppColors.navy,
                      onTap: () => Get.to(() => const KidsHome()),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
