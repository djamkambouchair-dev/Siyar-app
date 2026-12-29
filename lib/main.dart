import 'dart:convert';
import 'dart:isolate';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme.dart';

final mode = ValueNotifier(ThemeMode.light);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final p = await SharedPreferences.getInstance();
  if (p.getBool('dark') ?? false) mode.value = ThemeMode.dark;
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: mode,
        builder: (context, m, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'سير أعلام النبلاء',
          theme: appTheme(Brightness.light),
          darkTheme: appTheme(Brightness.dark),
          themeMode: m,
          builder: (c, child) =>
              Directionality(textDirection: TextDirection.rtl, child: child!),
          home: const Cover(),
        ),
      );
}

class Cover extends StatelessWidget {
  const Cover({super.key});

  Widget line(String t, double size, Color color) => Text(t,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: size, color: color, height: 1.6));

  // نجمة ثمانية من مربعين متقاطعين
  Widget star() {
    Widget square(double angle) => Transform.rotate(
        angle: angle,
        child: Container(
            width: 74,
            height: 74,
            decoration:
                BoxDecoration(border: Border.all(color: gold, width: 2))));
    return SizedBox(
        height: 120,
        child: Stack(alignment: Alignment.center, children: [
          square(0),
          square(0.785398),
          const Icon(Icons.menu_book, color: gold, size: 36),
        ]));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF166B50), Color(0xFF06231A)])),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: Column(children: [
                  line('بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ', 26, gold),
                  const SizedBox(height: 28),
                  star(),
                  const SizedBox(height: 28),
                  const Divider(color: gold, thickness: 1.5),
                  line('سِيَرُ أَعْلَامِ النُّبَلَاءِ', 36, Colors.white),
                  line('للإمام شمس الدين الذهبي', 20, Colors.white70),
                  const Divider(color: gold, thickness: 1.5),
                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: gold,
                          side: const BorderSide(color: gold, width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(vertical: 10)),
                      onPressed: () => Navigator.pushReplacement(context,
                          MaterialPageRoute(builder: (_) => const Home())),
                      child: const Text('ابدأ القراءة',
                          style: TextStyle(fontSize: 22, fontFamily: 'Amiri')),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => showAboutDialog(
                          context: context,
                          applicationName: 'سير أعلام النبلاء',
                          applicationLegalese:
                              'للإمام الذهبي.\nالنص الرقمي من مشروع OpenITI (نسخة المكتبة الشاملة) برخصة CC BY-NC-SA 4.0، بعد إزالة رموز التنسيق وتقسيمه. تطبيق مجاني بلا إعلانات.'),
                    child: const Text('عن التطبيق',
                        style: TextStyle(color: Colors.white70)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

String norm(String s) => s
    .replaceAll(RegExp('[\u064B-\u0652]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

List decode(String s) {
  final List d = jsonDecode(s);
  for (final e in d) {
    e['k'] = norm(e['n']);
  }
  return d;
}

Widget card(IconData icon, String title, String? sub, VoidCallback onTap) =>
    Card(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      child: ListTile(
        leading: Icon(icon, color: gold, size: 30),
        title: Text(title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 21)),
        subtitle: sub == null
            ? null
            : Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis),
        onTap: onTap,
      ),
    );

// دالة مستقلة حتى لا تنتقل حالة الشاشة إلى الـ Isolate
Future<List> decodeInBackground(String raw) => Isolate.run(() => decode(raw));

Future<List<int>> searchText(List<String> texts, String q) => Isolate.run(() => [
      for (var i = 0; i < texts.length; i++)
        if (norm(texts[i]).contains(q)) i
    ]);

class _HomeState extends State<Home> {
  List all = [];
  Set<String> fav = {};
  SharedPreferences? prefs;
  String q = '';
  Set<int>? hits;
  bool busy = false;
  bool onlyFav = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  String? error;

  Future<void> load() async {
    try {
      final raw = await rootBundle.loadString('assets/data/siyar.json');
      final data = await decodeInBackground(raw);
      // ملف التجربة لا يحتوي على id
      for (var i = 0; i < data.length; i++) {
        data[i]['id'] = i;
      }
      final p = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        all = data;
        prefs = p;
        fav = (p.getStringList('fav') ?? []).toSet();
      });
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Future<void> deep() async {
    final query = q;
    final needle = norm(query.trim());
    if (needle.isEmpty) return;
    setState(() => busy = true);
    final r = await searchText([for (final e in all) e['x'] as String], needle);
    if (!mounted) return;
    setState(() {
      busy = false;
      if (query == q) hits = r.toSet();
    });
  }

  void toggle(int id) {
    setState(() => fav.contains('$id') ? fav.remove('$id') : fav.add('$id'));
    prefs?.setStringList('fav', fav.toList());
  }

  void openEntry(int id) {
    prefs?.setInt('last', id);
    Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => Reader(
                    e: all[id],
                    isFav: () => fav.contains('$id'),
                    toggle: () => toggle(id))))
        .then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final needle = norm(q.trim());
    final list = all
        .where((e) =>
            (hits?.contains(e['id']) ?? (e['k'] as String).contains(needle)) &&
            (!onlyFav || fav.contains('${e['id']}')))
        .toList();
    final last = prefs?.getInt('last');
    final today = all.isEmpty
        ? 0
        : DateTime.now().difference(DateTime(2026)).inDays.abs() % all.length;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('سير أعلام النبلاء'), actions: [
        IconButton(
            tooltip: 'المفضلة',
            icon: Icon(onlyFav ? Icons.bookmark : Icons.bookmark_border),
            onPressed: () => setState(() => onlyFav = !onlyFav)),
        IconButton(
            tooltip: 'الوضع الليلي',
            icon: Icon(dark ? Icons.light_mode : Icons.dark_mode),
            onPressed: () {
              mode.value = dark ? ThemeMode.light : ThemeMode.dark;
              prefs?.setBool('dark', !dark);
            }),
      ]),
      body: all.isEmpty
          ? Center(
              child: error == null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('تعذر تحميل الكتاب\n$error')))
          : Column(children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  textInputAction: TextInputAction.search,
                  onChanged: (v) => setState(() {
                    q = v;
                    hits = null;
                  }),
                  onSubmitted: (_) => deep(),
                  decoration: InputDecoration(
                      hintText: 'ابحث بالاسم',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                          tooltip: 'البحث في المتن',
                          icon: const Icon(Icons.manage_search),
                          onPressed: deep),
                      border: const OutlineInputBorder()),
                ),
              ),
              if (busy) const LinearProgressIndicator(),
              if (q.isEmpty && !onlyFav) ...[
                card(Icons.wb_sunny, 'ترجمة اليوم', all[today]['n'],
                    () => openEntry(today)),
                if (last != null && last < all.length)
                  card(Icons.history, 'متابعة القراءة', all[last]['n'],
                      () => openEntry(last)),
                const Divider(color: gold, indent: 14, endIndent: 14),
              ],
              Expanded(
                child: list.isEmpty
                    ? const Center(child: Text('لا توجد نتائج'))
                    : ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (c, i) {
                          final e = list[i];
                          final head = i == 0 || list[i - 1]['t'] != e['t'];
                          return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (head)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 16, 16, 4),
                                    child: Text(e['t'],
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            fontSize: 22,
                                            color: Theme.of(c)
                                                .colorScheme
                                                .secondary)),
                                  ),
                                card(Icons.person, e['n'], null,
                                    () => openEntry(e['id'])),
                              ]);
                        }),
              ),
            ]),
    );
  }
}

class Reader extends StatefulWidget {
  const Reader(
      {super.key, required this.e, required this.isFav, required this.toggle});
  final Map e;
  final bool Function() isFav;
  final void Function() toggle;
  @override
  State<Reader> createState() => _ReaderState();
}

class _ReaderState extends State<Reader> {
  double size = 22;
  @override
  Widget build(BuildContext context) {
    final parts = (widget.e['x'] as String).split('\n');
    return Scaffold(
      appBar: AppBar(actions: [
        IconButton(
            tooltip: 'تصغير الخط',
            icon: const Icon(Icons.text_decrease),
            onPressed: () =>
                setState(() => size = (size - 2).clamp(16, 36).toDouble())),
        IconButton(
            tooltip: 'تكبير الخط',
            icon: const Icon(Icons.text_increase),
            onPressed: () =>
                setState(() => size = (size + 2).clamp(16, 36).toDouble())),
        IconButton(
            tooltip: 'المفضلة',
            icon: Icon(widget.isFav() ? Icons.bookmark : Icons.bookmark_border),
            onPressed: () {
              widget.toggle();
              setState(() {});
            }),
      ]),
      body: SafeArea(
        child: ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: parts.length + 1,
          itemBuilder: (c, i) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(i == 0 ? widget.e['n'] : parts[i - 1],
                textAlign: i == 0 ? TextAlign.center : TextAlign.justify,
                style: TextStyle(
                    fontSize: i == 0 ? size + 4 : size,
                    height: 2,
                    color: i == 0 ? Theme.of(c).colorScheme.secondary : null)),
          ),
        ),
      ),
    );
  }
}
