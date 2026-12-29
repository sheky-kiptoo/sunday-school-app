import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../services/people_service.dart';
import '../theme.dart';

class PeopleTab extends StatefulWidget {
  final VoidCallback onChanged; // so the roster list can refresh

  const PeopleTab({super.key, required this.onChanged});

  @override
  State<PeopleTab> createState() => _PeopleTabState();
}

class _PeopleTabState extends State<PeopleTab> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    future = PeopleService.everyone();
  }

  void reload() {
    setState(() {
      future = PeopleService.everyone();
    });
    widget.onChanged();
  }

  void message(String title, String text) {
    Get.snackbar(
      title,
      text,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
    );
  }

  String nameOf(Map<String, dynamic> p) =>
      ((p['full_name'] as String?) ?? '').trim();

  String emailOf(Map<String, dynamic> p) =>
      ((p['email'] as String?) ?? '').trim();

  Future<void> addPerson() async {
    final created = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => const _AddPersonDialog(),
    );
    if (created == null || !mounted) return;
    reload();
    await showLoginDetails(
      context,
      name: created['name']!,
      email: created['email']!,
      password: created['password']!,
      isReset: false,
    );
  }

  Future<bool> confirm(String title, String text, String button) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(button),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> resetPassword(Map<String, dynamic> p) async {
    final name = nameOf(p).isEmpty ? 'this person' : nameOf(p);
    final ok = await confirm(
      'Reset password?',
      'A new temporary password will be made for $name. '
          'Their old password stops working straight away.',
      'Reset',
    );
    if (!ok) return;

    final password = PeopleService.generatePassword();
    try {
      await PeopleService.resetPassword(p['id'] as String, password);
      if (!mounted) return;
      await showLoginDetails(
        context,
        name: nameOf(p),
        email: emailOf(p),
        password: password,
        isReset: true,
      );
    } on PeopleException catch (e) {
      message('Could not reset', e.message);
    } catch (_) {
      message('Could not reset', 'Check your internet and try again.');
    }
  }

  Future<void> changeRole(Map<String, dynamic> p) async {
    final makeAdmin = p['role'] != 'admin';
    final name = nameOf(p).isEmpty ? 'This person' : nameOf(p);
    final ok = await confirm(
      makeAdmin ? 'Make an admin?' : 'Make a teacher?',
      makeAdmin
          ? '$name will be able to manage lessons, events, teachers and reports.'
          : '$name will lose access to the admin screens.',
      'Yes',
    );
    if (!ok) return;
    try {
      await PeopleService.setRole(p['id'] as String, makeAdmin);
      reload();
      message(
        'Saved',
        makeAdmin ? '$name is now an admin.' : '$name is now a teacher.',
      );
    } on PeopleException catch (e) {
      message('Could not save', e.message);
    } catch (_) {
      message('Could not save', 'Check your internet and try again.');
    }
  }

  Future<void> openPerson(Map<String, dynamic> p) async {
    final isAdmin = p['role'] == 'admin';
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                nameOf(p).isEmpty ? 'No name yet' : nameOf(p),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(emailOf(p)),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.lock_reset),
              title: const Text('Reset password'),
              onTap: () => Navigator.pop(context, 'reset'),
            ),
            ListTile(
              leading: Icon(
                isAdmin
                    ? Icons.person_outline
                    : Icons.admin_panel_settings_outlined,
              ),
              title: Text(isAdmin ? 'Make a teacher' : 'Make an admin'),
              onTap: () => Navigator.pop(context, 'role'),
            ),
          ],
        ),
      ),
    );
    if (choice == 'reset') await resetPassword(p);
    if (choice == 'role') await changeRole(p);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addPerson,
        elevation: 0,
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.background,
        icon: const Icon(Icons.person_add),
        label: const Text('Add teacher'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Could not load. Check your internet.'),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: reload,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }

              final people = snapshot.data!;
              final admins = people.where((p) => p['role'] == 'admin').length;

              return RefreshIndicator(
                onRefresh: () async => reload(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${people.length - admins} teachers • $admins admins. '
                        'Tap a person to reset their password.',
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ),
                    for (final p in people)
                      Card(
                        child: ListTile(
                          onTap: () => openPerson(p),
                          leading: CircleAvatar(
                            backgroundColor: AppColors.navy,
                            child: Text(
                              nameOf(p).isEmpty
                                  ? '?'
                                  : nameOf(p)[0].toUpperCase(),
                              style: const TextStyle(
                                color: AppColors.background,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            nameOf(p).isEmpty ? 'No name yet' : nameOf(p),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: nameOf(p).isEmpty ? AppColors.gold : null,
                            ),
                          ),
                          subtitle: Text(
                            emailOf(p).isEmpty ? 'No email saved' : emailOf(p),
                          ),
                          trailing: p['role'] == 'admin'
                              ? const Text(
                                  'Admin',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.gold,
                                  ),
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// Shown once after an account is created or a password is reset.
// The password cannot be looked up again later.
Future<void> showLoginDetails(
  BuildContext context, {
  required String name,
  required String email,
  required String password,
  required bool isReset,
}) {
  final first = name.trim().isEmpty ? '' : name.trim().split(' ').first;
  final text = StringBuffer()
    ..writeln('Hello${first.isEmpty ? '' : ' $first'},')
    ..writeln(
      isReset
          ? 'your Sunday School app password has been reset.'
          : 'your Sunday School app account is ready.',
    )
    ..writeln()
    ..writeln('App link: [paste the app link here]')
    ..writeln('Email: $email')
    ..writeln('Password: $password')
    ..writeln()
    ..write(
      'Please sign in and change your password under Profile > Change password.',
    );
  final message = text.toString();

  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(isReset ? 'Password reset' : 'Account created'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Send these details privately, for example on WhatsApp. '
              'The password is only shown now.',
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.field,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SelectableText(message),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: message));
            Get.snackbar(
              'Copied',
              'Paste it into WhatsApp.',
              snackPosition: SnackPosition.BOTTOM,
              margin: const EdgeInsets.all(16),
            );
          },
          child: const Text('Copy message'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}

class _AddPersonDialog extends StatefulWidget {
  const _AddPersonDialog();

  @override
  State<_AddPersonDialog> createState() => _AddPersonDialogState();
}

class _AddPersonDialogState extends State<_AddPersonDialog> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  String password = PeopleService.generatePassword();
  bool makeAdmin = false;
  bool saving = false;
  String? error;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    super.dispose();
  }

  Future<void> create() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim().toLowerCase();
    if (name.isEmpty) {
      setState(() => error = "Please enter the person's name");
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => error = 'Please enter a valid email address');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await PeopleService.createPerson(
        fullName: name,
        email: email,
        password: password,
        admin: makeAdmin,
      );
      if (!mounted) return;
      Navigator.pop(context, {
        'name': name,
        'email': email,
        'password': password,
      });
    } on PeopleException catch (e) {
      if (mounted) {
        setState(() {
          error = e.message;
          saving = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          error =
              'Could not reach the server. Check your internet and try again.';
          saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Add a teacher'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                helperText: 'As it should appear on the roster',
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
              decoration: BoxDecoration(
                color: AppColors.field,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Temporary password',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                        SelectableText(
                          password,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Make a different password',
                    onPressed: saving
                        ? null
                        : () => setState(
                            () => password = PeopleService.generatePassword(),
                          ),
                  ),
                ],
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Also an admin'),
              subtitle: const Text('Can manage lessons, reports and teachers'),
              value: makeAdmin,
              onChanged: saving ? null : (v) => setState(() => makeAdmin = v),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  error!,
                  style: TextStyle(color: Colors.red.shade700),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: saving ? null : create,
          child: saving
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 3),
                )
              : const Text('Create account'),
        ),
      ],
    );
  }
}
