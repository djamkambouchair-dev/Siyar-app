import 'dart:convert';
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

class _HomeState extends State<Home> {
  List all = [];
  Set<String> fav = {};
  String q = '';
  int tab = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final data =
        jsonDecode(await rootBundle.loadString('assets/data/siyar.json'));
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      all = data;
      fav = (p.getStringList('fav') ?? []).toSet();
    });
  }

  Future<void> toggle(String n) async {
    setState(() => fav.contains(n) ? fav.remove(n) : fav.add(n));
    final p = await SharedPreferences.getInstance();
    await p.setStringList('fav', fav.toList());
  }

  @override
  Widget build(BuildContext context) {
    final list = all
        .where((e) =>
            norm(e['n']).contains(norm(q.trim())) &&
            (tab == 0 || fav.contains(e['n'])))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('سير أعلام النبلاء')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            onChanged: (v) => setState(() => q = v),
            decoration: const InputDecoration(
                hintText: 'ابحث باسم العَلَم',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder()),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(child: Text('لا توجد تراجم هنا'))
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
                              padding:
                                  const EdgeInsets.fromLTRB(16, 16, 16, 4),
                              child: Text(e['t'],
                                  style: TextStyle(
                                      fontSize: 24,
                                      color: Theme.of(c)
                                          .colorScheme
                                          .secondary)),
                            ),
                          ListTile(
                            leading: const Icon(Icons.diamond_outlined,
                                color: gold),
                            title: Text(e['n'],
                                style: const TextStyle(fontSize: 20)),
                            trailing: Text('ت ${e['y']}هـ'),
                            onTap: () => Navigator.push(
                                c,
                                MaterialPageRoute(
                                    builder: (_) => Reader(
                                        e: e,
                                        isFav: () => fav.contains(e['n']),
                                        toggle: () => toggle(e['n'])))),
                          ),
                        ]);
                  }),
        ),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.layers), label: 'الطبقات'),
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
  final Future<void> Function() toggle;
  @override
  State<Reader> createState() => _ReaderState();
}

class _ReaderState extends State<Reader> {
  double size = 22;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.e['n']), actions: [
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
              icon: Icon(
                  widget.isFav() ? Icons.bookmark : Icons.bookmark_border),
              onPressed: () {
                widget.toggle();
                setState(() {});
              }),
        ]),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Text(widget.e['x'],
                textAlign: TextAlign.justify,
                style: TextStyle(fontSize: size, height: 2)),
          ),
        ),
      );
}
