import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> showChangePasswordDialog(BuildContext context) {
  return showDialog(
    context: context,
    builder: (context) => const ChangePasswordDialog(),
  );
}

class ChangePasswordDialog extends StatefulWidget {
  const ChangePasswordDialog({super.key});

  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  final controller = TextEditingController();
  bool hidePassword = true;
  bool saving = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final newPassword = controller.text;
    if (newPassword.length < 8) {
      Get.snackbar('Password', 'Please use at least 8 characters');
      return;
    }
    setState(() => saving = true);
    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      if (!mounted) return;
      Navigator.pop(context);
      Get.snackbar('Password', 'Your password has been changed');
    } on AuthException catch (e) {
      Get.snackbar('Could not change password', e.message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Change password'),
      content: TextField(
        controller: controller,
        obscureText: hidePassword,
        decoration: InputDecoration(
          labelText: 'New password',
          helperText: 'At least 8 characters',
          suffixIcon: IconButton(
            icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off),
            onPressed: () => setState(() => hidePassword = !hidePassword),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: saving ? null : save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
