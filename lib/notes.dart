import 'package:flutter/material.dart';
import 'core.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});
  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  String q = '';

  void _open(Map<String, dynamic>? n) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => NoteEditor(note: n)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المعرفة والملاحظات')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _open(null), icon: const Icon(Icons.add), label: const Text('ملاحظة')),
      body: ListenableBuilder(
        listenable: S,
        builder: (c, _) {
          var l = S.list('notes');
          if (q.isNotEmpty) {
            l = l.where((n) => '${n['t']} ${n['b']}'.contains(q)).toList();
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'ابحث في ملاحظاتك',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onChanged: (v) => setState(() => q = v.trim()),
                ),
              ),
              Expanded(
                child: l.isEmpty
                    ? emptyState(q.isEmpty ? 'احفظ أفكارك ومعلوماتك هنا' : 'لا نتائج للبحث', Icons.lightbulb_outline)
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 90),
                        itemCount: l.length,
                        itemBuilder: (_, i) {
                          final n = l[i];
                          return Dismissible(
                            key: ValueKey(n['id']),
                            background: delBg(),
                            onDismissed: (_) => del('notes', n['id']),
                            child: Card(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              child: ListTile(
                                title: Text((n['t'] as String).isEmpty ? 'بدون عنوان' : '${n['t']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text('${n['b']}', maxLines: 2, overflow: TextOverflow.ellipsis),
                                trailing: Text('${n['d']}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                onTap: () => _open(n),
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

class NoteEditor extends StatefulWidget {
  final Map<String, dynamic>? note;
  const NoteEditor({super.key, this.note});
  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  late final t = TextEditingController(text: widget.note?['t'] ?? '');
  late final b = TextEditingController(text: widget.note?['b'] ?? '');
  late final String id = widget.note?['id'] ?? newId();
  bool deleted = false;

  void _save() {
    if (deleted) return;
    final title = t.text.trim();
    final body = b.text.trim();
    if (title.isEmpty && body.isEmpty) {
      if (widget.note != null) del('notes', id);
      return;
    }
    if (widget.note == null) {
      add('notes', {'id': id, 't': title, 'b': body, 'd': today()});
    } else {
      upd('notes', id, (m) {
        m['t'] = title;
        m['b'] = body;
        m['d'] = today();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvoked: (_) => _save(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.note == null ? 'ملاحظة جديدة' : 'تعديل'),
          actions: [
            if (widget.note != null)
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () async {
                  if (await confirm(context, 'حذف هذه الملاحظة؟')) {
                    deleted = true;
                    await del('notes', id);
                    if (mounted) Navigator.pop(context);
                  }
                },
              ),
            IconButton(icon: const Icon(Icons.check), onPressed: () => Navigator.pop(context)),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(controller: t, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold), decoration: const InputDecoration(hintText: 'العنوان', border: InputBorder.none)),
              const Divider(),
              Expanded(
                child: TextField(controller: b, maxLines: null, expands: true, textAlignVertical: TextAlignVertical.top, decoration: const InputDecoration(hintText: 'اكتب هنا...', border: InputBorder.none)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
