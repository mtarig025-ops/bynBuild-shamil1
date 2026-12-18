import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'core.dart';

const _api = 'https://api.alquran.cloud/v1';

Future<List<Map<String, dynamic>>> loadIndex() async {
  final c = S.p.getString('q_index');
  if (c != null) {
    return (jsonDecode(c) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
  final r = await http.get(Uri.parse('$_api/surah')).timeout(const Duration(seconds: 20));
  if (r.statusCode != 200) throw Exception('http');
  final d = jsonDecode(utf8.decode(r.bodyBytes))['data'] as List;
  final out = d
      .map<Map<String, dynamic>>((e) => {'n': e['number'], 'name': e['name'], 'c': e['numberOfAyahs']})
      .toList();
  await S.p.setString('q_index', jsonEncode(out));
  return out;
}

Future<List<Map<String, dynamic>>> loadSurah(int n) async {
  final c = S.p.getString('q_s_$n');
  if (c != null) {
    return (jsonDecode(c) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
  final r = await http.get(Uri.parse('$_api/surah/$n/quran-uthmani')).timeout(const Duration(seconds: 20));
  if (r.statusCode != 200) throw Exception('http');
  final d = jsonDecode(utf8.decode(r.bodyBytes))['data']['ayahs'] as List;
  final out = d.map<Map<String, dynamic>>((a) => {'n': a['numberInSurah'], 't': a['text']}).toList();
  await S.p.setString('q_s_$n', jsonEncode(out));
  return out;
}

class QuranScreen extends StatelessWidget {
  const QuranScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(title: const Text('القرآن الكريم'), bottom: tabsBar(['الورد', 'السور', 'الأذكار'])),
        body: const TabBarView(children: [_WirdTab(), _SurahsTab(), _AdhkarTab()]),
      ),
    );
  }
}

class _WirdTab extends StatelessWidget {
  const _WirdTab();
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: S,
      builder: (c, _) {
        final read = S.readOn(today()).length;
        final goal = S.goal;
        final pr = (read / goal).clamp(0.0, 1.0).toDouble();
        final bs = int.tryParse(S.str('qb_s'));
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 10),
            Center(
              child: SizedBox(
                width: 170,
                height: 170,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 170,
                      height: 170,
                      child: CircularProgressIndicator(value: pr, strokeWidth: 12, color: gold, backgroundColor: Colors.grey.withOpacity(0.25)),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$read / $goal', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                        const Text('آية اليوم'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(child: Text(read >= goal ? 'أتممت وردك اليوم، تقبّل الله منك 🌙' : 'بقي ${goal - read} آية لإتمام وردك')),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => Navigator.push(
                c,
                MaterialPageRoute(
                  builder: (_) => bs != null
                      ? ReaderScreen(n: bs, name: S.str('qb_name'), start: int.tryParse(S.str('qb_a')) ?? 0)
                      : const ReaderScreen(n: 1, name: 'الفاتحة'),
                ),
              ),
              icon: const Icon(Icons.play_arrow),
              label: Text(bs != null ? 'تابع القراءة: ${S.str('qb_name')} - آية ${S.str('qb_a')}' : 'ابدأ القراءة'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final v = await askText(c, 'عدد الآيات يومياً', initial: '$goal', number: true);
                final n = v == null ? null : parseNum(v)?.toInt();
                if (n != null && n > 0) S.setStr('goal', '$n');
              },
              icon: const Icon(Icons.flag),
              label: const Text('تعديل الورد اليومي'),
            ),
            const SizedBox(height: 16),
            const Text('اضغط على أي آية أثناء القراءة لتسجيلها في وردك وحفظ مكان توقفك.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
          ],
        );
      },
    );
  }
}

class _SurahsTab extends StatefulWidget {
  const _SurahsTab();
  @override
  State<_SurahsTab> createState() => _SurahsTabState();
}

class _SurahsTabState extends State<_SurahsTab> {
  late Future<List<Map<String, dynamic>>> f = loadIndex();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: f,
      builder: (c, s) {
        if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (s.hasError || s.data == null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.wifi_off, size: 56, color: Colors.grey),
                const SizedBox(height: 8),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32),
                  child: Text('تعذّر تحميل السور. يلزم اتصال بالإنترنت أول مرة فقط، ثم تُحفظ للقراءة بدون إنترنت.', textAlign: TextAlign.center),
                ),
                const SizedBox(height: 12),
                FilledButton(onPressed: () => setState(() => f = loadIndex()), child: const Text('إعادة المحاولة')),
              ],
            ),
          );
        }
        final l = s.data!;
        return ListView.separated(
          itemCount: l.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final e = l[i];
            return ListTile(
              leading: CircleAvatar(child: Text('${e['n']}', style: const TextStyle(fontSize: 13))),
              title: Text('${e['name']}', style: const TextStyle(fontSize: 18)),
              subtitle: Text('${e['c']} آية'),
              onTap: () => Navigator.push(
                c,
                MaterialPageRoute(builder: (_) => ReaderScreen(n: e['n'] as int, name: '${e['name']}')),
              ),
            );
          },
        );
      },
    );
  }
}

class ReaderScreen extends StatefulWidget {
  final int n;
  final String name;
  final int start;
  const ReaderScreen({super.key, required this.n, required this.name, this.start = 0});
  @override
  State<ReaderScreen> createState() => _ReaderState();
}

class _ReaderState extends State<ReaderScreen> {
  List<Map<String, dynamic>>? ayahs;
  bool err = false;
  double fs = 24;
  final key = GlobalKey();

  @override
  void initState() {
    super.initState();
    fs = double.tryParse(S.str('qfs', '24')) ?? 24;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      err = false;
      ayahs = null;
    });
    try {
      final a = await loadSurah(widget.n);
      if (!mounted) return;
      setState(() => ayahs = a);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = key.currentContext;
        if (c != null) Scrollable.ensureVisible(c, alignment: 0.3);
      });
    } catch (_) {
      if (mounted) setState(() => err = true);
    }
  }

  void _mark(int a) {
    S.setMany({'qb_s': '${widget.n}', 'qb_a': '$a', 'qb_name': widget.name});
    S.markRead(['${widget.n}:$a']);
  }

  void _size(double d) {
    setState(() => fs = (fs + d).clamp(16.0, 44.0));
    S.p.setString('qfs', '$fs');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.name),
        actions: [
          IconButton(icon: const Icon(Icons.text_decrease), onPressed: () => _size(-2)),
          IconButton(icon: const Icon(Icons.text_increase), onPressed: () => _size(2)),
          IconButton(
            tooltip: 'أتممت السورة',
            icon: const Icon(Icons.done_all),
            onPressed: ayahs == null
                ? null
                : () {
                    S.markRead(ayahs!.map((e) => '${widget.n}:${e['n']}'));
                    snack(context, 'تم تسجيل السورة في وردك');
                  },
          ),
        ],
      ),
      body: err
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wifi_off, size: 56, color: Colors.grey),
                  const SizedBox(height: 8),
                  const Text('تعذّر تحميل السورة. تحقق من الإنترنت.'),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _load, child: const Text('إعادة المحاولة')),
                ],
              ),
            )
          : ayahs == null
              ? const Center(child: CircularProgressIndicator())
              : ListenableBuilder(
                  listenable: S,
                  builder: (c, _) {
                    final rd = S.readOn(today());
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: ayahs!.map((e) {
                          final a = e['n'] as int;
                          final read = rd.contains('${widget.n}:$a');
                          final bm = S.str('qb_s') == '${widget.n}' && S.str('qb_a') == '$a';
                          return InkWell(
                            key: a == widget.start ? key : null,
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _mark(a),
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 3),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: read ? gold.withOpacity(0.12) : null,
                                border: bm ? Border.all(color: gold, width: 1.5) : null,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: Text('${e['t']}', style: TextStyle(fontSize: fs, height: 2.0))),
                                  const SizedBox(width: 8),
                                  CircleAvatar(radius: 13, child: Text('$a', style: const TextStyle(fontSize: 11))),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
    );
  }
}

class Dh {
  final String t;
  final int n;
  const Dh(this.t, this.n);
}

const _kursi = Dh('اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَن ذَا الَّذِي يَشْفَعُ عِندَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ', 1);
const _tahlil = 'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ';

final List<Dh> _common = [
  _kursi,
  const Dh('قُلْ هُوَ اللَّهُ أَحَدٌ\nاللَّهُ الصَّمَدُ\nلَمْ يَلِدْ وَلَمْ يُولَدْ\nوَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ', 3),
  const Dh('قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ\nمِن شَرِّ مَا خَلَقَ\nوَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ\nوَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ\nوَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ', 3),
  const Dh('قُلْ أَعُوذُ بِرَبِّ النَّاسِ\nمَلِكِ النَّاسِ\nإِلَٰهِ النَّاسِ\nمِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ\nالَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ\nمِنَ الْجِنَّةِ وَالنَّاسِ', 3),
  const Dh('اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ', 1),
  const Dh('بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ', 3),
  const Dh('سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 100),
  const Dh(_tahlil, 10),
  const Dh('أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ', 100),
];

final Map<String, List<Dh>> _adhkar = {
  'morning': [
    const Dh('أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ', 1),
    const Dh('اللَّهُمَّ بِكَ أَصْبَحْنَا وَبِكَ أَمْسَيْنَا وَبِكَ نَحْيَا وَبِكَ نَمُوتُ وَإِلَيْكَ النُّشُورُ', 1),
    ..._common,
  ],
  'evening': [
    const Dh('أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ', 1),
    const Dh('اللَّهُمَّ بِكَ أَمْسَيْنَا وَبِكَ أَصْبَحْنَا وَبِكَ نَحْيَا وَبِكَ نَمُوتُ وَإِلَيْكَ الْمَصِيرُ', 1),
    ..._common,
  ],
  'prayer': [
    const Dh('أَسْتَغْفِرُ اللَّهَ', 3),
    const Dh('اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ', 1),
    const Dh('سُبْحَانَ اللَّهِ', 33),
    const Dh('الْحَمْدُ لِلَّهِ', 33),
    const Dh('اللَّهُ أَكْبَرُ', 33),
    const Dh(_tahlil, 1),
    _kursi,
  ],
};

class _AdhkarTab extends StatefulWidget {
  const _AdhkarTab();
  @override
  State<_AdhkarTab> createState() => _AdhkarTabState();
}

class _AdhkarTabState extends State<_AdhkarTab> {
  String cat = 'morning';
  final Map<String, int> left = {};

  @override
  Widget build(BuildContext context) {
    final items = _adhkar[cat]!;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 8,
            children: [
              for (final e in const {'morning': 'الصباح', 'evening': 'المساء', 'prayer': 'بعد الصلاة'}.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: cat == e.key,
                  onSelected: (_) => setState(() => cat = e.key),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            itemCount: items.length,
            itemBuilder: (_, i) {
              final d = items[i];
              final k = '$cat$i';
              final l = left[k] ?? d.n;
              return Card(
                color: l == 0 ? Colors.green.withOpacity(0.15) : null,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: l == 0
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          setState(() => left[k] = l - 1);
                        },
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Text(d.t, textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, height: 1.9)),
                        const SizedBox(height: 8),
                        l == 0
                            ? const Icon(Icons.check_circle, color: Colors.green)
                            : Text('المتبقي: $l من ${d.n}  (اضغط للعدّ)', style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
