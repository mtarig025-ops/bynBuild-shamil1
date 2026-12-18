import 'package:flutter/material.dart';
import 'core.dart';

const expCats = ['المنزل', 'الطعام', 'المواصلات', 'فواتير', 'صحة', 'تعليم', 'أخرى'];
const incCats = ['راتب', 'أعمال', 'هدية', 'أخرى'];

String _month() => today().substring(0, 7);

double monthSum(String type) {
  final m = _month();
  double s = 0;
  for (final t in S.list('tx')) {
    if (t['type'] == type && (t['date'] as String).startsWith(m)) s += (t['amt'] as num).toDouble();
  }
  return s;
}

double balanceAll() {
  double s = 0;
  for (final t in S.list('tx')) {
    final a = (t['amt'] as num).toDouble();
    s += t['type'] == 'in' ? a : -a;
  }
  return s;
}

class MoneyScreen extends StatelessWidget {
  const MoneyScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(title: const Text('أموالي'), bottom: tabsBar(['المعاملات', 'الديون', 'الميزانية'])),
        body: const TabBarView(children: [_TxTab(), _DebtsTab(), _BudgetTab()]),
      ),
    );
  }
}

Future<void> _addTx(BuildContext c) async {
  var type = 'out';
  var cat = expCats.first;
  var date = DateTime.now();
  final amt = TextEditingController();
  final note = TextEditingController();
  final ok = await showDialog<bool>(
    context: c,
    builder: (d) => StatefulBuilder(
      builder: (d, st) {
        final cats = type == 'out' ? expCats : incCats;
        if (!cats.contains(cat)) cat = cats.first;
        return AlertDialog(
          title: const Text('معاملة جديدة'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'out', label: Text('مصروف')),
                    ButtonSegment(value: 'in', label: Text('دخل')),
                  ],
                  selected: {type},
                  onSelectionChanged: (s) => st(() => type = s.first),
                ),
                const SizedBox(height: 12),
                TextField(controller: amt, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'المبلغ')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: cat,
                  decoration: const InputDecoration(labelText: 'الفئة'),
                  items: cats.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => st(() => cat = v ?? cat),
                ),
                const SizedBox(height: 8),
                TextField(controller: note, decoration: const InputDecoration(labelText: 'ملاحظة (اختياري)')),
                TextButton.icon(
                  onPressed: () async {
                    final x = await showDatePicker(context: d, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100));
                    if (x != null) st(() => date = x);
                  },
                  icon: const Icon(Icons.event),
                  label: Text(dstr(date)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('حفظ')),
          ],
        );
      },
    ),
  );
  if (ok != true) return;
  final a = parseNum(amt.text);
  if (a == null || a <= 0) {
    if (c.mounted) snack(c, 'أدخل مبلغاً صحيحاً');
    return;
  }
  await add('tx', {'id': newId(), 'type': type, 'amt': a, 'cat': cat, 'note': note.text.trim(), 'date': dstr(date)});
}

class _TxTab extends StatelessWidget {
  const _TxTab();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _addTx(context), icon: const Icon(Icons.add), label: const Text('معاملة')),
      body: ListenableBuilder(
        listenable: S,
        builder: (c, _) {
          final l = S.list('tx');
          l.sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));
          return ListView(
            padding: const EdgeInsets.only(bottom: 90),
            children: [
              Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF1FA05A), Color(0xFF0E7A40)]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('الرصيد الحالي', style: TextStyle(color: Colors.white70)),
                    Text('${fmt(balanceAll())} ${S.cur}', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('هذا الشهر: دخل ${fmt(monthSum('in'))}  |  مصروف ${fmt(monthSum('out'))}', style: const TextStyle(color: Colors.white)),
                  ],
                ),
              ),
              if (l.isEmpty) SizedBox(height: 300, child: emptyState('لا توجد معاملات بعد', Icons.receipt_long)),
              for (final t in l)
                Dismissible(
                  key: ValueKey(t['id']),
                  background: delBg(),
                  onDismissed: (_) => del('tx', t['id']),
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: (t['type'] == 'in' ? Colors.green : Colors.red).withOpacity(0.15),
                        child: Icon(t['type'] == 'in' ? Icons.arrow_downward : Icons.arrow_upward, color: t['type'] == 'in' ? Colors.green : Colors.red),
                      ),
                      title: Text('${t['cat']}${(t['note'] as String).isEmpty ? '' : ' - ${t['note']}'}'),
                      subtitle: Text('${t['date']}'),
                      trailing: Text(
                        '${t['type'] == 'in' ? '+' : '-'}${fmt(t['amt'] as num)}',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: t['type'] == 'in' ? Colors.green : Colors.red),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _DebtsTab extends StatelessWidget {
  const _DebtsTab();

  Future<void> _add(BuildContext c) async {
    var dir = 'owed';
    final who = TextEditingController();
    final amt = TextEditingController();
    final ok = await showDialog<bool>(
      context: c,
      builder: (d) => StatefulBuilder(
        builder: (d, st) => AlertDialog(
          title: const Text('دين جديد'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'owed', label: Text('لي عنده')),
                  ButtonSegment(value: 'owe', label: Text('عليّ له')),
                ],
                selected: {dir},
                onSelectionChanged: (s) => st(() => dir = s.first),
              ),
              const SizedBox(height: 12),
              TextField(controller: who, decoration: const InputDecoration(labelText: 'الاسم')),
              TextField(controller: amt, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'المبلغ')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final a = parseNum(amt.text);
    if (a == null || a <= 0 || who.text.trim().isEmpty) {
      if (c.mounted) snack(c, 'أدخل الاسم والمبلغ بشكل صحيح');
      return;
    }
    await add('debts', {'id': newId(), 'who': who.text.trim(), 'amt': a, 'dir': dir, 'paid': false});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _add(context), icon: const Icon(Icons.add), label: const Text('دين')),
      body: ListenableBuilder(
        listenable: S,
        builder: (c, _) {
          final l = S.list('debts');
          double owed = 0, owe = 0;
          for (final d in l) {
            if (d['paid'] == true) continue;
            final a = (d['amt'] as num).toDouble();
            if (d['dir'] == 'owed') {
              owed += a;
            } else {
              owe += a;
            }
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 90),
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [const Text('لي'), Text('${fmt(owed)} ${S.cur}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))])))),
                    Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [const Text('عليّ'), Text('${fmt(owe)} ${S.cur}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))])))),
                  ],
                ),
              ),
              if (l.isEmpty) SizedBox(height: 260, child: emptyState('لا توجد ديون مسجلة', Icons.handshake)),
              for (final d in l)
                Dismissible(
                  key: ValueKey(d['id']),
                  background: delBg(),
                  onDismissed: (_) => del('debts', d['id']),
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: ListTile(
                      leading: Checkbox(value: d['paid'] == true, onChanged: (v) => upd('debts', d['id'], (m) => m['paid'] = v == true)),
                      title: Text('${d['who']}', style: TextStyle(decoration: d['paid'] == true ? TextDecoration.lineThrough : null)),
                      subtitle: Text(d['dir'] == 'owed' ? 'لي عنده' : 'عليّ له'),
                      trailing: Text(fmt(d['amt'] as num), style: TextStyle(fontWeight: FontWeight.bold, color: d['dir'] == 'owed' ? Colors.green : Colors.red)),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _BudgetTab extends StatelessWidget {
  const _BudgetTab();
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: S,
      builder: (c, _) {
        final budget = double.tryParse(S.str('budget', '0')) ?? 0;
        final spent = monthSum('out');
        final pr = budget > 0 ? (spent / budget).clamp(0.0, 1.0).toDouble() : 0.0;
        final m = _month();
        final byCat = <String, double>{};
        for (final t in S.list('tx')) {
          if (t['type'] == 'out' && (t['date'] as String).startsWith(m)) {
            byCat[t['cat'] as String] = (byCat[t['cat']] ?? 0) + (t['amt'] as num).toDouble();
          }
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    SizedBox(
                      width: 90,
                      height: 90,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox.expand(child: CircularProgressIndicator(value: pr, strokeWidth: 9, color: pr >= 1 ? Colors.red : Colors.green, backgroundColor: Colors.grey.withOpacity(0.25))),
                          Text('${(pr * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('الميزانية الشهرية: ${fmt(budget)} ${S.cur}'),
                          const SizedBox(height: 4),
                          Text('المصروف: ${fmt(spent)} ${S.cur}'),
                          const SizedBox(height: 4),
                          Text('المتبقي: ${fmt(budget - spent)} ${S.cur}', style: TextStyle(fontWeight: FontWeight.bold, color: budget - spent < 0 ? Colors.red : Colors.green)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final v = await askText(c, 'الميزانية الشهرية', initial: budget > 0 ? '${budget.round()}' : '', number: true);
                final n = v == null ? null : parseNum(v);
                if (n != null && n >= 0) S.setStr('budget', '$n');
              },
              icon: const Icon(Icons.edit),
              label: const Text('تعديل الميزانية'),
            ),
            const SizedBox(height: 16),
            const Text('مصروفات هذا الشهر حسب الفئة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            if (byCat.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('لا توجد مصروفات هذا الشهر', style: TextStyle(color: Colors.grey)))),
            for (final e in (byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value))))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    Row(children: [Expanded(child: Text(e.key)), Text('${fmt(e.value)} ${S.cur}  (${(e.value / spent * 100).round()}%)')]),
                    const SizedBox(height: 4),
                    ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: e.value / spent, minHeight: 8, color: gold, backgroundColor: Colors.grey.withOpacity(0.2))),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
