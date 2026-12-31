import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/change_password_dialog.dart';
import 'welcome_screen.dart';
import '../widgets/class_time_dialog.dart';

class ProfileTab extends StatelessWidget {
  final Map<String, dynamic>? profile;
  final VoidCallback onChanged; // tells the parent to reload the profile

  const ProfileTab({super.key, required this.profile, required this.onChanged});

  Future<void> editName(BuildContext context) async {
    final newName = await showDialog<String>(
      context: context,
      builder: (_) =>
          _EditNameDialog(initial: (profile?['full_name'] as String?) ?? ''),
    );
    if (newName == null || newName.isEmpty) return;
    try {
      await AuthService.updateName(newName);
      onChanged();
      Get.snackbar(
        'Profile',
        'Name updated',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } catch (e) {
      Get.snackbar(
        'Could not save',
        'Check your internet and try again.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  Future<void> signOut() async {
    await AuthService.signOut();
    Get.offAll(() => const WelcomeScreen());
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final fullName = ((profile?['full_name'] as String?) ?? '').trim();
    final role = (profile?['role'] as String?) ?? 'teacher';
    final initial = fullName.isEmpty ? '?' : fullName[0].toUpperCase();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SizedBox(height: 12),
              Center(
                child: CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.navy,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: AppColors.background,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  fullName.isEmpty ? 'No name yet' : fullName,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Center(child: Text(user?.email ?? '')),
              const SizedBox(height: 10),
              Center(
                child: Chip(
                  label: Text(role == 'admin' ? 'Admin' : 'Teacher'),
                  backgroundColor: AppColors.field,
                  side: BorderSide.none,
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Column(
                  children: [
                    const Divider(height: 1),
                    if (role == 'admin') ...[
                      ListTile(
                        leading: const Icon(Icons.schedule),
                        title: const Text('Class time'),
                        subtitle: const Text(
                          'Used to check when registers are taken',
                        ),
                        onTap: () => showClassTimeDialog(context),
                      ),
                      const Divider(height: 1),
                    ],
                    ListTile(
                      leading: const Icon(Icons.edit_outlined),
                      title: const Text('Edit name'),
                      subtitle: const Text(
                        'Use the name on the teachers roster',
                      ),
                      onTap: () => editName(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.vpn_key_outlined),
                      title: const Text('Change password'),
                      onTap: () => showChangePasswordDialog(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.logout),
                      title: const Text('Sign out'),
                      onTap: signOut,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditNameDialog extends StatefulWidget {
  final String initial;

  const _EditNameDialog({required this.initial});

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final TextEditingController controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Your name'),
      content: TextField(
        controller: controller,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
