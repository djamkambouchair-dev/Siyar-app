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
                      onPressed: () => Navigator.push(context,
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

void showEntry(BuildContext context, List all, int id) {
  SharedPreferences.getInstance().then((p) => p.setInt('last2', id));
  Navigator.push(context,
      MaterialPageRoute(builder: (_) => Reader(all: all, id: id)));
}

void showIndex(BuildContext context, List all) => Navigator.push(
    context, MaterialPageRoute(builder: (_) => IndexPage(all: all)));

Widget indexButton(BuildContext context, List all) => IconButton(
    tooltip: 'الفهرس',
    icon: const Icon(Icons.list_alt),
    onPressed: () => showIndex(context, all));

Widget heading(BuildContext c, String t) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(t,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 22, color: Theme.of(c).colorScheme.secondary)),
    );

Widget entries(List all, List list) => ListView.builder(
      itemCount: list.length,
      itemBuilder: (c, i) {
        final e = list[i];
        final head =
            e['t'] != '' && (i == 0 || list[i - 1]['t'] != e['t']);
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (head) heading(c, e['t']),
              card(Icons.person, e['n'], null,
                  () => showEntry(c, all, e['id'])),
            ]);
      },
    );

class EntryList extends StatelessWidget {
  const EntryList(
      {super.key, required this.title, required this.all, required this.list});
  final String title;
  final List all, list;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            leading: const BackButton(),
            title: Text(title),
            actions: [indexButton(context, all)]),
        body: SafeArea(child: entries(all, list)),
      );
}

class IndexPage extends StatelessWidget {
  const IndexPage({super.key, required this.all});
  final List all;
  @override
  Widget build(BuildContext context) {
    final groups = <String, List>{};
    for (final e in all) {
      final t = e['t'] == '' ? 'تراجم' : e['t'];
      groups.putIfAbsent('${e['v'] ?? 1}|$t', () => []).add(e);
    }
    final keys = groups.keys.toList();
    return Scaffold(
      appBar: AppBar(leading: const BackButton(), title: const Text('الفهرس')),
      body: SafeArea(
        child: ListView.builder(
          itemCount: keys.length,
          itemBuilder: (c, i) {
            final k = keys[i].split('|');
            final list = groups[keys[i]]!;
            final head = i == 0 || keys[i - 1].split('|')[0] != k[0];
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (head) heading(c, 'المجلد ${k[0]}'),
                  ListTile(
                    title: Text(k[1], style: const TextStyle(fontSize: 20)),
                    trailing: Text('${list.length}'),
                    onTap: () => Navigator.push(
                        c,
                        MaterialPageRoute(
                            builder: (_) =>
                                EntryList(title: k[1], all: all, list: list))),
                  ),
                ]);
          },
        ),
      ),
    );
  }
}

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
        fav = (p.getStringList('fav2') ?? []).toSet();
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
    prefs?.setStringList('fav2', fav.toList());
  }

  Future<void> openEntry(int id) async {
    prefs?.setInt('last2', id);
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => Reader(all: all, id: id)));
    if (!mounted) return;
    setState(() => fav = (prefs?.getStringList('fav2') ?? []).toSet());
  }

  @override
  Widget build(BuildContext context) {
    final needle = norm(q.trim());
    final list = all
        .where((e) =>
            (hits?.contains(e['id']) ?? (e['k'] as String).contains(needle)) &&
            (!onlyFav || fav.contains('${e['id']}')))
        .toList();
    final last = prefs?.getInt('last2');
    final today = all.isEmpty
        ? 0
        : DateTime.now().difference(DateTime(2026)).inDays.abs() % all.length;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
          leading: const BackButton(),
          title: const Text('سير أعلام النبلاء'), actions: [
        indexButton(context, all),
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
                child: q.isEmpty && !onlyFav
                    ? volumes()
                    : list.isEmpty
                        ? const Center(child: Text('لا توجد نتائج'))
                        : entries(all, list),
              ),
            ]),
    );
  }

  Widget volumes() {
    final byVol = <int, List>{};
    for (final e in all) {
      byVol.putIfAbsent(e['v'] ?? 1, () => []).add(e);
    }
    final keys = byVol.keys.toList()..sort();
    return ListView.builder(
      itemCount: keys.length,
      itemBuilder: (c, i) {
        final list = byVol[keys[i]]!;
        final title = 'المجلد ${keys[i]}';
        return card(
            Icons.menu_book,
            title,
            'عدد العناوين: ${list.length}',
            () => Navigator.push(
                c,
                MaterialPageRoute(
                    builder: (_) =>
                        EntryList(title: title, all: all, list: list))));
      },
    );
  }
}

class Reader extends StatefulWidget {
  const Reader({super.key, required this.all, required this.id});
  final List all;
  final int id;
  @override
  State<Reader> createState() => _ReaderState();
}

class _ReaderState extends State<Reader> {
  double size = 22;
  bool saved = false;
  Map get e => widget.all[widget.id];

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() => saved =
          (p.getStringList('fav2') ?? []).contains('${widget.id}'));
    });
  }

  Future<void> toggle() async {
    final p = await SharedPreferences.getInstance();
    final f = (p.getStringList('fav2') ?? []).toSet();
    final id = '${widget.id}';
    f.contains(id) ? f.remove(id) : f.add(id);
    await p.setStringList('fav2', f.toList());
    if (mounted) setState(() => saved = f.contains(id));
  }

  @override
  Widget build(BuildContext context) {
    final parts = (e['x'] as String).split('\n');
    return Scaffold(
      appBar: AppBar(leading: const BackButton(), actions: [
        indexButton(context, widget.all),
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
            icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
            onPressed: toggle),
      ]),
      body: SafeArea(
        child: ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: parts.length + 1,
          itemBuilder: (c, i) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(i == 0 ? e['n'] : parts[i - 1],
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
