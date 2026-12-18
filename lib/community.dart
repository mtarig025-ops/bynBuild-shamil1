import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'core.dart';

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  Future<void> _add(BuildContext c) async {
    final title = TextEditingController();
    final desc = TextEditingController();
    String? path;
    String? fname;
    final ok = await showDialog<bool>(
      context: c,
      builder: (d) => StatefulBuilder(
        builder: (d, st) => AlertDialog(
          title: const Text('إضافة درس أو ملف'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: title, decoration: const InputDecoration(labelText: 'العنوان')),
                TextField(controller: desc, maxLines: 3, decoration: const InputDecoration(labelText: 'الوصف / الملخص')),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      final r = await FilePicker.platform.pickFiles();
                      if (r != null && r.files.single.path != null) {
                        final src = r.files.single.path!;
                        final dir = await getApplicationDocumentsDirectory();
                        final name = r.files.single.name;
                        final dest = File('${dir.path}/${newId()}_$name');
                        await File(src).copy(dest.path);
                        st(() {
                          path = dest.path;
                          fname = name;
                        });
                      }
                    } catch (_) {
                      if (c.mounted) snack(c, 'تعذّر اختيار الملف');
                    }
                  },
                  icon: const Icon(Icons.attach_file),
                  label: Text(fname ?? 'إرفاق ملف (اختياري)', overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    if (title.text.trim().isEmpty) {
      if (c.mounted) snack(c, 'العنوان مطلوب');
      return;
    }
    await add('lessons', {'id': newId(), 'title': title.text.trim(), 'desc': desc.text.trim(), 'path': path ?? '', 'fname': fname ?? '', 'd': today()});
  }

  Future<void> _share(BuildContext c, Map<String, dynamic> l) async {
    final text = '${l['title']}\n${l['desc']}'.trim();
    try {
      final p = l['path'] as String;
      if (p.isNotEmpty && await File(p).exists()) {
        await Share.shareXFiles([XFile(p)], text: text);
      } else {
        await Share.share(text);
      }
    } catch (_) {
      if (c.mounted) snack(c, 'تعذّرت المشاركة');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مجتمعي')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _add(context), icon: const Icon(Icons.add), label: const Text('إضافة')),
      body: ListenableBuilder(
        listenable: S,
        builder: (c, _) {
          final l = S.list('lessons');
          return Column(
            children: [
              Container(
                width: double.infinity,
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: gold.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                child: const Text('احفظ دروسك وملفاتك هنا، وشاركها مع زملائك عبر واتساب أو تيليجرام أو أي تطبيق بزر المشاركة.'),
              ),
              Expanded(
                child: l.isEmpty
                    ? emptyState('لا توجد دروس أو ملفات بعد', Icons.groups)
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 90),
                        itemCount: l.length,
                        itemBuilder: (_, i) {
                          final e = l[i];
                          return Dismissible(
                            key: ValueKey(e['id']),
                            background: delBg(),
                            onDismissed: (_) => del('lessons', e['id']),
                            child: Card(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              child: ListTile(
                                leading: Icon((e['fname'] as String).isEmpty ? Icons.article : Icons.insert_drive_file, color: navy),
                                title: Text('${e['title']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text([
                                  if ((e['desc'] as String).isNotEmpty) '${e['desc']}',
                                  if ((e['fname'] as String).isNotEmpty) '📎 ${e['fname']}',
                                ].join('\n')),
                                isThreeLine: (e['desc'] as String).isNotEmpty && (e['fname'] as String).isNotEmpty,
                                trailing: IconButton(icon: const Icon(Icons.share), onPressed: () => _share(c, e)),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
