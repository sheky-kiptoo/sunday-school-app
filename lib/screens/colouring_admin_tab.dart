import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/colouring_service.dart';
import '../theme.dart';

import 'dart:typed_data';

import '../services/sunday_service.dart';

class ColouringAdminTab extends StatefulWidget {
  const ColouringAdminTab({super.key});

  @override
  State<ColouringAdminTab> createState() => _ColouringAdminTabState();
}

class _ColouringAdminTabState extends State<ColouringAdminTab> {
  late Future<List<Map<String, dynamic>>> future;

  @override
  void initState() {
    super.initState();
    future = ColouringService.all();
  }

  void reload() {
    setState(() {
      future = ColouringService.all();
    });
  }

  void message(String title, String text) {
    Get.snackbar(
      title,
      text,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
    );
  }

  String ageLabel(dynamic id) => id == null ? 'All ages' : 'Champions $id';

  Future<void> add() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => const _AddPictureDialog(),
    );
    if (saved == true) {
      reload();
      message('Saved', 'The picture was added.');
    }
  }

  Future<void> approve(String id) async {
    try {
      await ColouringService.approve(id);
      reload();
      message('Approved', 'Children can now see this picture.');
    } catch (_) {
      message('Could not approve', 'Check your internet and try again.');
    }
  }

  Future<void> remove(Map<String, dynamic> p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Delete this picture?'),
        content: Text('"${p['title']}" will be removed for good.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ColouringService.delete(
        p['id'] as String,
        p['image_path'] as String,
      );
      reload();
    } catch (_) {
      message('Could not delete', 'Check your internet and try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: add,
        elevation: 0,
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.background,
        icon: const Icon(Icons.add_photo_alternate_outlined),
        label: const Text('Add picture'),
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

              final pictures = snapshot.data!;
              if (pictures.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No colouring pictures yet.\n'
                      'Tap "Add picture" to upload the first one.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () async => reload(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  children: [
                    for (final p in pictures)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  color: Colors.white,
                                  child: Image.network(
                                    ColouringService.url(
                                      p['image_path'] as String,
                                    ),
                                    fit: BoxFit.contain,
                                    errorBuilder: (context, error, stack) =>
                                        const Icon(
                                          Icons.image_not_supported_outlined,
                                        ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p['title'] as String,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      '${ageLabel(p['class_id'])}  •  '
                                      '${p['status'] == 'approved' ? 'Approved' : 'Draft'}'
                                      '${p['service_date'] == null ? '' : '  •  ${p['service_date']}'}',
                                    ),
                                  ],
                                ),
                              ),
                              if (p['status'] == 'approved')
                                const Icon(
                                  Icons.check_circle,
                                  color: AppColors.navy,
                                )
                              else
                                TextButton(
                                  onPressed: () => approve(p['id'] as String),
                                  child: const Text('Approve'),
                                ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline),
                                tooltip: 'Delete',
                                onPressed: () => remove(p),
                              ),
                            ],
                          ),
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

class _AddPictureDialog extends StatefulWidget {
  const _AddPictureDialog();

  @override
  State<_AddPictureDialog> createState() => _AddPictureDialogState();
}

class _AddPictureDialogState extends State<_AddPictureDialog> {
  final titleController = TextEditingController();
  Uint8List? bytes;
  String ext = '';
  String mime = '';
  int ageId = 0; // 0 means all ages
  DateTime? sunday; // null means any Sunday
  bool saving = false;
  String? error;

  @override
  void dispose() {
    titleController.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return;

    final name = file.name.toLowerCase();
    String? e;
    String? m;
    if (name.endsWith('.png')) {
      e = 'png';
      m = 'image/png';
    } else if (name.endsWith('.jpg') || name.endsWith('.jpeg')) {
      e = 'jpg';
      m = 'image/jpeg';
    } else if (name.endsWith('.webp')) {
      e = 'webp';
      m = 'image/webp';
    }
    if (e == null || m == null) {
      setState(() => error = 'Please choose a PNG, JPG or WEBP picture');
      return;
    }

    final data = await file.readAsBytes();
    if (data.length > ColouringService.maxBytes) {
      setState(
        () => error = 'That picture is over 3 MB. Please choose a smaller one.',
      );
      return;
    }
    setState(() {
      bytes = data;
      ext = e!;
      mime = m!;
      error = null;
    });
  }

  Future<void> pickSunday() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: sunday ?? SundayService.thisSunday(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
      selectableDayPredicate: (d) => d.weekday == DateTime.sunday,
    );
    if (picked != null) setState(() => sunday = picked);
  }

  Future<void> save(bool approved) async {
    final title = titleController.text.trim();
    if (bytes == null) {
      setState(() => error = 'Please choose a picture first');
      return;
    }
    if (title.isEmpty) {
      setState(() => error = 'Please give the picture a title');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await ColouringService.add(
        title: title,
        classId: ageId == 0 ? null : ageId,
        serviceDate: sunday,
        bytes: bytes!,
        ext: ext,
        mime: mime,
        approved: approved,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on StorageException catch (e) {
      if (mounted) {
        setState(() {
          error = 'Upload failed: ${e.message}';
          saving = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Could not save. Check your internet and try again.';
          saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Add a colouring picture'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (bytes != null)
              Container(
                height: 180,
                width: double.infinity,
                color: Colors.white,
                child: Image.memory(bytes!, fit: BoxFit.contain),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: saving ? null : pick,
              icon: const Icon(Icons.image_outlined),
              label: Text(
                bytes == null ? 'Choose a picture' : 'Choose a different one',
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: ageId,
              items: const [
                DropdownMenuItem(value: 0, child: Text('All ages')),
                DropdownMenuItem(
                  value: 1,
                  child: Text('Champions 1 (under 6)'),
                ),
                DropdownMenuItem(value: 2, child: Text('Champions 2 (6 to 9)')),
                DropdownMenuItem(
                  value: 3,
                  child: Text('Champions 3 (10 to 13)'),
                ),
              ],
              onChanged: saving ? null : (v) => setState(() => ageId = v ?? 0),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: saving ? null : pickSunday,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(
                      sunday == null
                          ? 'For any Sunday'
                          : SundayService.prettyDate(sunday!),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (sunday != null)
                  IconButton(
                    tooltip: 'Any Sunday',
                    icon: const Icon(Icons.close),
                    onPressed: saving
                        ? null
                        : () => setState(() => sunday = null),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Plain black outlines on white print best. Maximum 3 MB.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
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
        OutlinedButton(
          onPressed: saving ? null : () => save(false),
          child: const Text('Save as draft'),
        ),
        FilledButton(
          onPressed: saving ? null : () => save(true),
          child: saving
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 3),
                )
              : const Text('Save & approve'),
        ),
      ],
    );
  }
}
