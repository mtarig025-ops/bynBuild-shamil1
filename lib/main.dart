import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core.dart';
import 'quran.dart';
import 'tasks.dart';
import 'money.dart';
import 'notes.dart';
import 'community.dart';
import 'tools.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await S.init();
  runApp(const ShamilApp());
}

ThemeData _theme(Brightness b) {
  final dark = b == Brightness.dark;
  final cs = ColorScheme.fromSeed(
    seedColor: navy,
    brightness: b,
    primary: dark ? const Color(0xFF8FB0FF) : navy,
    secondary: gold,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: cs,
    scaffoldBackgroundColor: dark ? const Color(0xFF0A1226) : const Color(0xFFF3F6FC),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF0E1A3A) : navy,
      foregroundColor: Colors.white,
      centerTitle: true,
    ),
  );
}

class ShamilApp extends StatelessWidget {
  const ShamilApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: S,
      builder: (context, _) {
        final m = S.str('theme', 'system');
        return MaterialApp(
          title: 'شامل',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: m == 'dark'
              ? ThemeMode.dark
              : m == 'light'
                  ? ThemeMode.light
                  : ThemeMode.system,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          home: const Shell(),
        );
      },
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (S.str('name').isEmpty && mounted) {
        final n = await askText(context, 'ما اسمك؟', hint: 'اكتب اسمك');
        await S.setStr('name', (n == null || n.isEmpty) ? 'صديقي' : n);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: i,
        children: const [HomePage(), ReportsPage(), SettingsPage()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (v) => setState(() => i = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'التقارير'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'الإعدادات'),
        ],
      ),
    );
  }
}

Widget _tile(BuildContext c, IconData ic, Color col, String t, String sub, Widget page) {
  return Material(
    color: col,
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => page)),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(ic, color: Colors.white, size: 34),
            const SizedBox(height: 8),
            Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 2),
            Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ],
        ),
      ),
    ),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: S,
      builder: (context, _) {
        final tasks = S.list('tasks');
        final done = tasks.where((t) => t['done'] == true).length;
        final pend = tasks.length - done;
        final pct = tasks.isEmpty ? 0.0 : done / tasks.length;
        final read = S.readOn(today()).length;
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 20, 22),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [navy, Color(0xFF1B4DB3)], begin: Alignment.topRight, end: Alignment.bottomLeft),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.asset('assets/logo.png', width: 48, height: 48)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('مرحباً ${S.str('name', 'صديقي')}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                            const Text('معاً نحو حياة أفضل', style: TextStyle(color: Colors.white70)),
                          ],
                        ),
                      ),
                      const Column(
                        children: [
                          Text('شامل', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, height: 1.1)),
                          Text('Shamil', style: TextStyle(color: gold, fontSize: 14, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text('كل يوم خطوة أقرب إلى أهدافك', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(value: pct, minHeight: 10, backgroundColor: Colors.white24, color: gold),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('${(pct * 100).round()}%', style: const TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 18)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text('تقدّم مهامك', style: TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.9,
              children: [
                _tile(context, Icons.menu_book, const Color(0xFF2E9E4F), 'القرآن', '$read آية اليوم', const QuranScreen()),
                _tile(context, Icons.task_alt, const Color(0xFF2A6FDB), 'مهامي', '$pend متبقية', const TasksScreen()),
                _tile(context, Icons.account_balance_wallet, const Color(0xFFF08C00), 'أموالي', '${fmt(balanceAll())} ${S.cur}', const MoneyScreen()),
                _tile(context, Icons.lightbulb, const Color(0xFF14A3A3), 'المعرفة', '${S.list('notes').length} ملاحظة', const NotesScreen()),
                _tile(context, Icons.groups, const Color(0xFF7B4FD6), 'مجتمعي', '${S.list('lessons').length} عنصر', const CommunityScreen()),
                _tile(context, Icons.apps, const Color(0xFF5B7399), 'أدوات', 'حاسبة ومحوّل', const ToolsScreen()),
              ],
            ),
          ],
        );
      },
    );
  }
}

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  Widget _card(String title, Widget child) => Card(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 10),
              child,
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التقارير')),
      body: ListenableBuilder(
        listenable: S,
        builder: (context, _) {
          final tasks = S.list('tasks');
          final done = tasks.where((t) => t['done'] == true).length;
          final habits = S.list('habits');
          final hDone = habits.where((h) => (h['days'] as List).contains(today())).length;
          final goals = S.list('goals');
          final gAvg = goals.isEmpty ? 0 : goals.fold<num>(0, (a, g) => a + (g['p'] as num)) / goals.length;
          final inc = monthSum('in');
          final exp = monthSum('out');
          final days = List.generate(7, (i) => DateTime.now().subtract(Duration(days: 6 - i)));
          final vals = days.map((d) => S.readOn(dstr(d)).length).toList();
          final mx = vals.fold<int>(1, (m, v) => v > m ? v : m);
          const wd = ['اث', 'ثل', 'أر', 'خم', 'جم', 'سب', 'أح'];
          return ListView(
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              _card('المهام والعادات والأهداف', Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('المهام المكتملة: $done من ${tasks.length}'),
                  const SizedBox(height: 4),
                  Text('عادات اليوم: $hDone من ${habits.length}'),
                  const SizedBox(height: 4),
                  Text('متوسط تقدّم الأهداف: ${gAvg.round()}%'),
                ],
              )),
              _card('الأموال هذا الشهر', Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الدخل: ${fmt(inc)} ${S.cur}', style: const TextStyle(color: Colors.green)),
                  const SizedBox(height: 4),
                  Text('المصروفات: ${fmt(exp)} ${S.cur}', style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 4),
                  Text('الصافي: ${fmt(inc - exp)} ${S.cur}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('الرصيد الكلي: ${fmt(balanceAll())} ${S.cur}'),
                ],
              )),
              _card('الورد القرآني (آخر 7 أيام)', Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(7, (i) => Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${vals[i]}', style: const TextStyle(fontSize: 11)),
                      const SizedBox(height: 4),
                      Container(
                        height: 80.0 * vals[i] / mx + 2,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(4)),
                      ),
                      const SizedBox(height: 4),
                      Text(wd[days[i].weekday - 1], style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                )),
              )),
            ],
          );
        },
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListenableBuilder(
        listenable: S,
        builder: (c, _) => ListView(
          children: [
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('الاسم'),
              subtitle: Text(S.str('name', 'صديقي')),
              onTap: () async {
                final v = await askText(c, 'الاسم', initial: S.str('name'));
                if (v != null && v.isNotEmpty) S.setStr('name', v);
              },
            ),
            ListTile(
              leading: const Icon(Icons.payments),
              title: const Text('رمز العملة'),
              subtitle: Text(S.cur),
              onTap: () async {
                final v = await askText(c, 'رمز العملة', initial: S.cur);
                if (v != null && v.isNotEmpty) S.setStr('cur', v);
              },
            ),
            ListTile(
              leading: const Icon(Icons.menu_book),
              title: const Text('الورد اليومي (عدد الآيات)'),
              subtitle: Text('${S.goal}'),
              onTap: () async {
                final v = await askText(c, 'عدد الآيات يومياً', initial: '${S.goal}', number: true);
                final n = v == null ? null : parseNum(v)?.toInt();
                if (n != null && n > 0) S.setStr('goal', '$n');
              },
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('المظهر'),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'system', label: Text('تلقائي')),
                        ButtonSegment(value: 'light', label: Text('نهاري')),
                        ButtonSegment(value: 'dark', label: Text('ليلي')),
                      ],
                      selected: {S.str('theme', 'system')},
                      onSelectionChanged: (s) => S.setStr('theme', s.first),
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.asset('assets/logo.png', width: 40, height: 40)),
              title: const Text('شامل 1.0'),
              subtitle: const Text('كل ما تحتاجه في تطبيق واحد • بياناتك محفوظة على جهازك'),
            ),
          ],
        ),
      ),
    );
  }
}
