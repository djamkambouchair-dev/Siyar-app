import 'dart:convert';
import 'dart:isolate';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme.dart';

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'سير أعلام النبلاء',
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        builder: (c, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const Cover(),
      );
}

class Cover extends StatelessWidget {
  const Cover({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: ink,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('بسم الله الرحمن الرحيم',
                    style: TextStyle(color: gold, fontSize: 24)),
                const SizedBox(height: 32),
                const Text('سير أعلام النبلاء',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 40)),
                const Text('للإمام الذهبي',
                    style: TextStyle(color: Colors.white70, fontSize: 20)),
                const SizedBox(height: 40),
                FilledButton(
                  onPressed: () => Navigator.pushReplacement(context,
                      MaterialPageRoute(builder: (_) => const Home())),
                  child: const Text('ابدأ القراءة'),
                ),
              ]),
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
  int tab = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final raw = await rootBundle.loadString('assets/data/siyar.json');
    final data = await Isolate.run(() => decode(raw));
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      all = data;
      prefs = p;
      fav = (p.getStringList('fav') ?? []).toSet();
    });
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
            (tab == 0 || fav.contains('${e['id']}')))
        .toList();
    final last = prefs?.getInt('last');
    return Scaffold(
      appBar: AppBar(title: const Text('سير أعلام النبلاء'), actions: [
        IconButton(
            tooltip: 'عن التطبيق',
            icon: const Icon(Icons.info_outline),
            onPressed: () => showAboutDialog(
                context: context,
                applicationName: 'سير أعلام النبلاء',
                applicationLegalese:
                    'للإمام الذهبي.\nالنص الرقمي من مشروع OpenITI (نسخة المكتبة الشاملة) برخصة CC BY-NC-SA 4.0، بعد إزالة رموز التنسيق وتقسيمه. تطبيق مجاني بلا إعلانات.')),
      ]),
      body: all.isEmpty
          ? const Center(child: CircularProgressIndicator())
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
              if (last != null && last < all.length && q.isEmpty)
                ListTile(
                  leading: const Icon(Icons.history, color: gold),
                  title: Text('متابعة القراءة: ${all[last]['n']}',
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => openEntry(last),
                ),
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
                                        style: TextStyle(
                                            fontSize: 22,
                                            color: Theme.of(c)
                                                .colorScheme
                                                .secondary)),
                                  ),
                                ListTile(
                                  leading: const Icon(Icons.diamond_outlined,
                                      color: gold),
                                  title: Text(e['n'],
                                      style: const TextStyle(fontSize: 20)),
                                  onTap: () => openEntry(e['id']),
                                ),
                              ]);
                        }),
              ),
            ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.layers), label: 'التراجم'),
          NavigationDestination(icon: Icon(Icons.bookmark), label: 'المفضلة'),
        ],
      ),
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
