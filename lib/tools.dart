import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'core.dart';

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    Widget t(IconData i, String n, Widget p) => Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => p)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(i, size: 40, color: gold),
              const SizedBox(height: 8),
              Text(n, style: const TextStyle(fontWeight: FontWeight.bold)),
            ]),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('أدوات مفيدة')),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(16),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        children: [
          t(Icons.calculate, 'الحاسبة', const CalcScreen()),
          t(Icons.currency_exchange, 'محوّل العملات', const CurrencyScreen()),
          t(Icons.straighten, 'محوّل الوحدات', const UnitScreen()),
          t(Icons.touch_app, 'المسبحة', const TasbihScreen()),
        ],
      ),
    );
  }
}

class _Parser {
  final String s;
  int i = 0;
  _Parser(String src) : s = src.replaceAll('×', '*').replaceAll('÷', '/').replaceAll('−', '-');

  double parse() {
    final r = expr();
    if (i != s.length) throw Exception('bad');
    return r;
  }

  double expr() {
    var v = term();
    while (i < s.length && (s[i] == '+' || s[i] == '-')) {
      final o = s[i++];
      final r = term();
      v = o == '+' ? v + r : v - r;
    }
    return v;
  }

  double term() {
    var v = factor();
    while (i < s.length && (s[i] == '*' || s[i] == '/')) {
      final o = s[i++];
      final r = factor();
      if (o == '/' && r == 0) throw Exception('div0');
      v = o == '*' ? v * r : v / r;
    }
    return v;
  }

  double factor() {
    if (i >= s.length) throw Exception('end');
    if (s[i] == '-') {
      i++;
      return -factor();
    }
    if (s[i] == '(') {
      i++;
      final v = expr();
      if (i >= s.length || s[i] != ')') throw Exception('paren');
      i++;
      return v;
    }
    final st = i;
    while (i < s.length && RegExp(r'[0-9.]').hasMatch(s[i])) {
      i++;
    }
    return double.parse(s.substring(st, i));
  }
}

String _numStr(double v) {
  if (v.isNaN || v.isInfinite) throw Exception('nan');
  final r = double.parse(v.toStringAsFixed(8));
  return r == r.roundToDouble() ? r.toInt().toString() : r.toString();
}

class CalcScreen extends StatefulWidget {
  const CalcScreen({super.key});
  @override
  State<CalcScreen> createState() => _CalcState();
}

class _CalcState extends State<CalcScreen> {
  String expr = '';
  String error = '';

  String get preview {
    if (expr.isEmpty) return '';
    try {
      return _numStr(_Parser(expr).parse());
    } catch (_) {
      return '';
    }
  }

  void press(String k) {
    setState(() {
      error = '';
      if (k == 'C') {
        expr = '';
      } else if (k == '⌫') {
        if (expr.isNotEmpty) expr = expr.substring(0, expr.length - 1);
      } else if (k == '=') {
        try {
          expr = _numStr(_Parser(expr).parse());
        } catch (_) {
          error = 'خطأ في العملية';
        }
      } else {
        expr += k;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['C', '⌫', '÷', '×'],
      ['7', '8', '9', '−'],
      ['4', '5', '6', '+'],
      ['1', '2', '3', '='],
      ['(', ')', '0', '.'],
    ];
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('الحاسبة')),
      body: Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            Expanded(
              child: Container(
                alignment: Alignment.bottomRight,
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(expr.isEmpty ? '0' : expr, style: const TextStyle(fontSize: 38), textAlign: TextAlign.right),
                    const SizedBox(height: 6),
                    Text(error.isNotEmpty ? error : preview, style: TextStyle(fontSize: 24, color: error.isNotEmpty ? Colors.red : Colors.grey)),
                  ],
                ),
              ),
            ),
            for (final r in rows)
              Row(
                children: [
                  for (final k in r)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(5),
                        child: SizedBox(
                          height: 64,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: k == '=' ? gold : ('÷×−+'.contains(k) ? cs.primaryContainer : cs.surfaceContainerHighest),
                              foregroundColor: k == '=' ? Colors.black : cs.onSurface,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            onPressed: () => press(k),
                            child: Text(k, style: const TextStyle(fontSize: 24)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

const _names = {
  'SDG': 'جنيه سوداني', 'USD': 'دولار أمريكي', 'SAR': 'ريال سعودي', 'EGP': 'جنيه مصري', 'AED': 'درهم إماراتي',
  'EUR': 'يورو', 'GBP': 'جنيه إسترليني', 'QAR': 'ريال قطري', 'KWD': 'دينار كويتي', 'TRY': 'ليرة تركية',
};

class CurrencyScreen extends StatefulWidget {
  const CurrencyScreen({super.key});
  @override
  State<CurrencyScreen> createState() => _CurrencyState();
}

class _CurrencyState extends State<CurrencyScreen> {
  Map<String, double> rates = {};
  String? updated;
  bool loading = true;
  bool offline = false;
  String from = 'USD';
  String to = 'SDG';
  final amt = TextEditingController(text: '1');

  @override
  void initState() {
    super.initState();
    final cached = S.str('fx');
    if (cached.isNotEmpty) {
      try {
        final m = jsonDecode(cached);
        rates = (m['r'] as Map).map((k, v) => MapEntry(k as String, (v as num).toDouble()));
        updated = m['t'] as String?;
      } catch (_) {}
    }
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      offline = false;
    });
    try {
      final r = await http.get(Uri.parse('https://open.er-api.com/v6/latest/USD')).timeout(const Duration(seconds: 15));
      final j = jsonDecode(r.body);
      if (j['result'] != 'success') throw Exception('api');
      rates = (j['rates'] as Map).map((k, v) => MapEntry(k as String, (v as num).toDouble()));
      updated = today();
      await S.p.setString('fx', jsonEncode({'r': rates, 't': updated}));
    } catch (_) {
      offline = true;
    }
    if (rates.isNotEmpty) {
      if (!rates.containsKey(from)) from = rates.keys.first;
      if (!rates.containsKey(to)) to = rates.keys.first;
    }
    if (mounted) setState(() => loading = false);
  }

  List<String> get codes {
    final k = rates.keys.toList()..sort();
    final top = _names.keys.where(rates.containsKey).toList();
    return [...top, ...k.where((e) => !top.contains(e))];
  }

  @override
  Widget build(BuildContext context) {
    final a = parseNum(amt.text);
    String res = '';
    if (a != null && rates.containsKey(from) && rates.containsKey(to)) {
      res = fmt(a / rates[from]! * rates[to]!);
    }
    DropdownMenuItem<String> item(String e) => DropdownMenuItem(value: e, child: Text(_names[e] != null ? '$e - ${_names[e]}' : e));
    return Scaffold(
      appBar: AppBar(title: const Text('محوّل العملات'), actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: loading ? null : _load)]),
      body: loading && rates.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : rates.isEmpty
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.wifi_off, size: 56, color: Colors.grey),
                    const SizedBox(height: 8),
                    const Text('يلزم اتصال بالإنترنت لتحميل الأسعار أول مرة'),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _load, child: const Text('إعادة المحاولة')),
                  ]),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    TextField(
                      controller: amt,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'المبلغ', border: OutlineInputBorder()),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: from,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'من', border: OutlineInputBorder()),
                      items: codes.map(item).toList(),
                      onChanged: (v) => setState(() => from = v ?? from),
                    ),
                    Center(
                      child: IconButton(
                        icon: const Icon(Icons.swap_vert),
                        onPressed: () => setState(() {
                          final t = from;
                          from = to;
                          to = t;
                        }),
                      ),
                    ),
                    DropdownButtonFormField<String>(
                      value: to,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'إلى', border: OutlineInputBorder()),
                      items: codes.map(item).toList(),
                      onChanged: (v) => setState(() => to = v ?? to),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(16)),
                      child: Column(children: [
                        Text(res.isEmpty ? '—' : '$res $to', style: const TextStyle(color: gold, fontSize: 28, fontWeight: FontWeight.bold)),
                      ]),
                    ),
                    const SizedBox(height: 10),
                    Text(offline ? 'لا يوجد اتصال، تُستخدم آخر أسعار محفوظة (${updated ?? ''})' : 'آخر تحديث: ${updated ?? ''}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
                    const Text('الأسعار إرشادية وقد تختلف عن أسعار السوق.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),
    );
  }
}

const Map<String, Map<String, double>> _units = {
  'الطول': {'متر': 1.0, 'كيلومتر': 1000.0, 'سنتيمتر': 0.01, 'ميل': 1609.344, 'قدم': 0.3048, 'بوصة': 0.0254},
  'الوزن': {'كيلوغرام': 1.0, 'غرام': 0.001, 'طن': 1000.0, 'رطل': 0.45359237, 'أونصة': 0.028349523125},
  'الحجم': {'لتر': 1.0, 'مللتر': 0.001, 'غالون': 3.785411784},
  'الحرارة': {'مئوية': 0.0, 'فهرنهايت': 0.0, 'كلفن': 0.0},
};

class UnitScreen extends StatefulWidget {
  const UnitScreen({super.key});
  @override
  State<UnitScreen> createState() => _UnitState();
}

class _UnitState extends State<UnitScreen> {
  String cat = 'الطول';
  late String from = _units[cat]!.keys.first;
  late String to = _units[cat]!.keys.elementAt(1);
  final amt = TextEditingController(text: '1');

  double _conv(double v) {
    if (cat == 'الحرارة') {
      double c;
      if (from == 'مئوية') {
        c = v;
      } else if (from == 'فهرنهايت') {
        c = (v - 32) * 5 / 9;
      } else {
        c = v - 273.15;
      }
      if (to == 'مئوية') return c;
      if (to == 'فهرنهايت') return c * 9 / 5 + 32;
      return c + 273.15;
    }
    final u = _units[cat]!;
    return v * u[from]! / u[to]!;
  }

  @override
  Widget build(BuildContext context) {
    final u = _units[cat]!;
    final a = parseNum(amt.text);
    final res = a == null ? '—' : _numStr(double.parse(_conv(a).toStringAsFixed(6)));
    DropdownMenuItem<String> item(String e) => DropdownMenuItem(value: e, child: Text(e));
    return Scaffold(
      appBar: AppBar(title: const Text('محوّل الوحدات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final k in _units.keys)
                ChoiceChip(
                  label: Text(k),
                  selected: cat == k,
                  onSelected: (_) => setState(() {
                    cat = k;
                    from = _units[k]!.keys.first;
                    to = _units[k]!.keys.elementAt(1);
                  }),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: amt,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            decoration: const InputDecoration(labelText: 'القيمة', border: OutlineInputBorder()),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: from,
            decoration: const InputDecoration(labelText: 'من', border: OutlineInputBorder()),
            items: u.keys.map(item).toList(),
            onChanged: (v) => setState(() => from = v ?? from),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: to,
            decoration: const InputDecoration(labelText: 'إلى', border: OutlineInputBorder()),
            items: u.keys.map(item).toList(),
            onChanged: (v) => setState(() => to = v ?? to),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(16)),
            child: Center(child: Text('$res $to', style: const TextStyle(color: gold, fontSize: 26, fontWeight: FontWeight.bold))),
          ),
        ],
      ),
    );
  }
}

class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});
  @override
  State<TasbihScreen> createState() => _TasbihState();
}

class _TasbihState extends State<TasbihScreen> {
  int count = int.tryParse(S.str('tasbih', '0')) ?? 0;
  int target = int.tryParse(S.str('tasbih_t', '33')) ?? 33;

  void _tap() {
    setState(() => count++);
    S.p.setString('tasbih', '$count');
    if (target > 0 && count % target == 0) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المسبحة'),
        actions: [
          IconButton(
            icon: const Icon(Icons.restart_alt),
            onPressed: () {
              setState(() => count = 0);
              S.p.setString('tasbih', '0');
            },
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              for (final t in const [33, 99, 100, 0])
                ChoiceChip(
                  label: Text(t == 0 ? 'مفتوح' : '$t'),
                  selected: target == t,
                  onSelected: (_) {
                    setState(() => target = t);
                    S.p.setString('tasbih_t', '$t');
                  },
                ),
            ],
          ),
          Expanded(
            child: Center(
              child: GestureDetector(
                onTap: _tap,
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [navy, Color(0xFF1B4DB3)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    border: Border.all(color: gold, width: 6),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$count', style: const TextStyle(color: Colors.white, fontSize: 64, fontWeight: FontWeight.bold)),
                      if (target > 0) Text('الدورة: ${count ~/ target}  |  ${count % target}/$target', style: const TextStyle(color: gold)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const Padding(padding: EdgeInsets.only(bottom: 24), child: Text('اضغط على الدائرة للتسبيح', style: TextStyle(color: Colors.grey))),
        ],
      ),
    );
  }
}
