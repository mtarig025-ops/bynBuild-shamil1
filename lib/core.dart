import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const navy = Color(0xFF0B2A6F);
const gold = Color(0xFFF5B301);

class Store extends ChangeNotifier {
  late SharedPreferences p;
  final Map<String, List<Map<String, dynamic>>> _cache = {};

  Future<void> init() async {
    p = await SharedPreferences.getInstance();
  }

  List<Map<String, dynamic>> _load(String k) {
    final s = p.getString(k);
    if (s == null) return <Map<String, dynamic>>[];
    try {
      return (jsonDecode(s) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  List<Map<String, dynamic>> list(String k) {
    final List<Map<String, dynamic>> c = _cache[k] ?? _load(k);
    _cache[k] = c;
    return c.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> setList(String k, List<Map<String, dynamic>> v) async {
    _cache[k] = v;
    notifyListeners();
    await p.setString(k, jsonEncode(v));
  }

  String str(String k, [String d = '']) => p.getString(k) ?? d;

  Future<void> setStr(String k, String v) async {
    await p.setString(k, v);
    notifyListeners();
  }

  Future<void> setMany(Map<String, String> m) async {
    for (final e in m.entries) {
      await p.setString(e.key, e.value);
    }
    notifyListeners();
  }

  String get cur => str('cur', 'ج.س');
  int get goal => int.tryParse(str('goal', '20')) ?? 20;

  Set<String> readOn(String d) => (p.getStringList('wird:$d') ?? []).toSet();

  Future<void> markRead(Iterable<String> keys) async {
    final s = readOn(today())..addAll(keys);
    notifyListeners();
    await p.setStringList('wird:${today()}', s.toList());
  }
}

final S = Store();

String dstr(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String today() => dstr(DateTime.now());
String newId() => DateTime.now().microsecondsSinceEpoch.toString();

String fmt(num v) {
  final a = v.abs();
  final s = a.toStringAsFixed(a == a.roundToDouble() ? 0 : 2);
  final parts = s.split('.');
  final ip = parts[0]
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  return (v < 0 ? '-' : '') + ip + (parts.length > 1 ? '.${parts[1]}' : '');
}

double? parseNum(String s) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  var t = s.trim().replaceAll('٫', '.').replaceAll('،', '.').replaceAll(',', '.');
  for (var i = 0; i < 10; i++) {
    t = t.replaceAll(ar[i], '$i');
  }
  return double.tryParse(t);
}

Future<void> add(String k, Map<String, dynamic> m) async {
  final l = S.list(k)..insert(0, m);
  await S.setList(k, l);
}

Future<void> upd(String k, String id, void Function(Map<String, dynamic>) f) async {
  final l = S.list(k);
  for (final e in l) {
    if (e['id'] == id) f(e);
  }
  await S.setList(k, l);
}

Future<void> del(String k, String id) async {
  final l = S.list(k)..removeWhere((e) => e['id'] == id);
  await S.setList(k, l);
}

void snack(BuildContext c, String m) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m)));
}

Future<bool> confirm(BuildContext c, String m) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (d) => AlertDialog(
      content: Text(m),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('نعم')),
      ],
    ),
  );
  return r == true;
}

Future<String?> askText(BuildContext c, String title,
    {String initial = '', String hint = '', bool number = false}) {
  final ctl = TextEditingController(text: initial);
  return showDialog<String>(
    context: c,
    builder: (d) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: ctl,
        autofocus: true,
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        decoration: InputDecoration(hintText: hint),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(d, ctl.text.trim()), child: const Text('حفظ')),
      ],
    ),
  );
}

TabBar tabsBar(List<String> t) => TabBar(
      labelColor: Colors.white,
      unselectedLabelColor: Colors.white70,
      indicatorColor: gold,
      tabs: t.map((e) => Tab(text: e)).toList(),
    );

Widget emptyState(String text, IconData icon) => Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Colors.grey),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );

Widget delBg() => Container(
      color: Colors.red,
      alignment: Alignment.center,
      child: const Icon(Icons.delete, color: Colors.white),
    );
