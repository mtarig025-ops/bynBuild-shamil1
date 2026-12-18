import 'package:flutter/material.dart';
import 'core.dart';

class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(title: const Text('مهامي'), bottom: tabsBar(['المهام', 'العادات', 'الأهداف'])),
        body: const TabBarView(children: [_TasksTab(), _HabitsTab(), _GoalsTab()]),
      ),
    );
  }
}

const _prNames = ['عالية', 'متوسطة', 'منخفضة'];
const _prColors = [Colors.red, Colors.orange, Colors.green];

class _TasksTab extends StatefulWidget {
  const _TasksTab();
  @override
  State<_TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends State<_TasksTab> {
  int filter = 0;

  Future<void> _add() async {
    final ctl = TextEditingController();
    var pr = 1;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, st) => AlertDialog(
          title: const Text('مهمة جديدة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: ctl, autofocus: true, decoration: const InputDecoration(labelText: 'عنوان المهمة')),
              const SizedBox(height: 12),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('عالية')),
                  ButtonSegment(value: 1, label: Text('متوسطة')),
                  ButtonSegment(value: 2, label: Text('منخفضة')),
                ],
                selected: {pr},
                onSelectionChanged: (s) => st(() => pr = s.first),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('إضافة')),
          ],
        ),
      ),
    );
    if (ok == true && ctl.text.trim().isNotEmpty) {
      await add('tasks', {'id': newId(), 'title': ctl.text.trim(), 'pr': pr, 'done': false});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(onPressed: _add, icon: const Icon(Icons.add), label: const Text('مهمة')),
      body: ListenableBuilder(
        listenable: S,
        builder: (c, _) {
          var l = S.list('tasks');
          if (filter == 1) l = l.where((t) => t['done'] != true).toList();
          if (filter == 2) l = l.where((t) => t['done'] == true).toList();
          l.sort((a, b) {
            final da = a['done'] == true ? 1 : 0;
            final db = b['done'] == true ? 1 : 0;
            if (da != db) return da - db;
            return (a['pr'] as int) - (b['pr'] as int);
          });
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (var i = 0; i < 3; i++)
                      ChoiceChip(
                        label: Text(const ['الكل', 'قيد التنفيذ', 'مكتملة'][i]),
                        selected: filter == i,
                        onSelected: (_) => setState(() => filter = i),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: l.isEmpty
                    ? emptyState('لا توجد مهام هنا. اضغط «مهمة» للبدء', Icons.task_alt)
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 90),
                        itemCount: l.length,
                        itemBuilder: (_, i) {
                          final t = l[i];
                          final done = t['done'] == true;
                          final pr = t['pr'] as int;
                          return Dismissible(
                            key: ValueKey(t['id']),
                            background: delBg(),
                            onDismissed: (_) => del('tasks', t['id']),
                            child: Card(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              child: ListTile(
                                leading: Checkbox(value: done, onChanged: (v) => upd('tasks', t['id'], (m) => m['done'] = v == true)),
                                title: Text('${t['title']}', style: TextStyle(decoration: done ? TextDecoration.lineThrough : null)),
                                subtitle: Text('الأولوية: ${_prNames[pr]}', style: TextStyle(color: _prColors[pr])),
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

int _streak(List days) {
  final s = days.cast<String>().toSet();
  var d = DateTime.now();
  if (!s.contains(dstr(d))) d = d.subtract(const Duration(days: 1));
  var n = 0;
  while (s.contains(dstr(d))) {
    n++;
    d = d.subtract(const Duration(days: 1));
  }
  return n;
}

class _HabitsTab extends StatelessWidget {
  const _HabitsTab();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('عادة'),
        onPressed: () async {
          final v = await askText(context, 'عادة جديدة', hint: 'مثال: شرب الماء');
          if (v != null && v.isNotEmpty) await add('habits', {'id': newId(), 'title': v, 'days': <String>[]});
        },
      ),
      body: ListenableBuilder(
        listenable: S,
        builder: (c, _) {
          final l = S.list('habits');
          if (l.isEmpty) return emptyState('أضف عاداتك اليومية وتابع سلسلة التزامك', Icons.local_fire_department);
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 90),
            itemCount: l.length,
            itemBuilder: (_, i) {
              final h = l[i];
              final days = List<String>.from(h['days'] as List);
              final doneToday = days.contains(today());
              final last7 = List.generate(7, (k) => dstr(DateTime.now().subtract(Duration(days: 6 - k))));
              return Dismissible(
                key: ValueKey(h['id']),
                background: delBg(),
                onDismissed: (_) => del('habits', h['id']),
                child: Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${h['title']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text('🔥 سلسلة ${_streak(days)} يوم'),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  for (final d in last7)
                                    Container(
                                      width: 14,
                                      height: 14,
                                      margin: const EdgeInsets.only(left: 4),
                                      decoration: BoxDecoration(shape: BoxShape.circle, color: days.contains(d) ? Colors.green : Colors.grey.withOpacity(0.3)),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton.filled(
                          style: IconButton.styleFrom(backgroundColor: doneToday ? Colors.green : null),
                          icon: Icon(doneToday ? Icons.check : Icons.add),
                          onPressed: () => upd('habits', h['id'], (m) {
                            final dd = List<String>.from(m['days'] as List);
                            if (doneToday) {
                              dd.remove(today());
                            } else {
                              dd.add(today());
                            }
                            m['days'] = dd;
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _GoalsTab extends StatelessWidget {
  const _GoalsTab();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('هدف'),
        onPressed: () async {
          final v = await askText(context, 'هدف جديد', hint: 'مثال: ختم القرآن');
          if (v != null && v.isNotEmpty) await add('goals', {'id': newId(), 'title': v, 'p': 0});
        },
      ),
      body: ListenableBuilder(
        listenable: S,
        builder: (c, _) {
          final l = S.list('goals');
          if (l.isEmpty) return emptyState('حدّد أهدافك وتابع تقدّمك نحوها', Icons.flag);
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 90),
            itemCount: l.length,
            itemBuilder: (_, i) {
              final g = l[i];
              final p = (g['p'] as num).toDouble();
              return Dismissible(
                key: ValueKey(g['id']),
                background: delBg(),
                onDismissed: (_) => del('goals', g['id']),
                child: Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text('${g['title']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                            Text('${p.round()}%', style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        Slider(
                          value: p,
                          min: 0,
                          max: 100,
                          divisions: 20,
                          onChanged: (v) => upd('goals', g['id'], (m) => m['p'] = v.round()),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
