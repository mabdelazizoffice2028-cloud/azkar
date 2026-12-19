import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
const _ch = MethodChannel('azkar/prefs');
Future<String?> prefGet(String k) async { try { return await _ch.invokeMethod<String>('get', {'key': k}); } catch (_) { return null; } }
Future<void> prefSet(String k, String v) async { try { await _ch.invokeMethod('set', {'key': k, 'value': v}); } catch (_) {} }
class Dhikr {
  final String id, text, virtue, countLabel; final int count;
  Dhikr(this.id, this.text, this.virtue, this.count, this.countLabel);
  factory Dhikr.fromJson(Map<String, dynamic> j) => Dhikr(j['id'], j['text'], j['virtue'] ?? '', j['count'] ?? 1, j['countLabel'] ?? '');
  String get short { final t = text.replaceAll('\n', ' '); return t.length > 70 ? '${t.substring(0, 70)}…' : t; }
}
void main() => runApp(const AzkarApp());
class AzkarApp extends StatelessWidget {
  const AzkarApp({super.key});
  @override Widget build(BuildContext context) {
    const primary = Color(0xFF0B5345);
    return MaterialApp(title: 'أذكار الصباح والمساء', debugShowCheckedModeBanner: false,
      builder: (c, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      theme: ThemeData(useMaterial3: true, fontFamily: 'NotoArabic',
        colorScheme: ColorScheme.fromSeed(seedColor: primary, primary: primary, secondary: const Color(0xFFC9A227)),
        scaffoldBackgroundColor: const Color(0xFFF7F5EF),
        appBarTheme: const AppBarTheme(backgroundColor: primary, foregroundColor: Colors.white, centerTitle: true),
        cardTheme: CardThemeData(color: Colors.white, elevation: 1, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)))),
      home: const HomePage());
  }
}
class HomePage extends StatefulWidget { const HomePage({super.key}); @override State<HomePage> createState() => _HomeState(); }
class _HomeState extends State<HomePage> {
  Map<String, List<Dhikr>> data = {}; Map<String, List<String>> order = {}; bool loading = true;
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final j = jsonDecode(await rootBundle.loadString('assets/azkar.json')) as Map<String, dynamic>;
    data = j.map((k, v) => MapEntry(k, (v as List).map((e) => Dhikr.fromJson(e)).toList()));
    for (final sec in ['morning', 'evening']) {
      var ids = data[sec]!.map((e) => e.id).toList();
      final saved = await prefGet('order_$sec');
      if (saved != null) { final s = (jsonDecode(saved) as List).cast<String>().where(ids.contains).toList(); s.addAll(ids.where((e) => !s.contains(e))); ids = s; }
      order[sec] = ids;
    }
    if (mounted) setState(() => loading = false);
  }
  List<Dhikr> ordered(String sec) { final m = {for (final d in data[sec]!) d.id: d}; return order[sec]!.map((id) => m[id]!).toList(); }
  Future<void> saveOrder(String sec, List<Dhikr> list) async { setState(() => order[sec] = list.map((e) => e.id).toList()); await prefSet('order_$sec', jsonEncode(order[sec])); }
  @override Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final h = DateTime.now().hour; final morning = h >= 3 && h < 15;
    return Scaffold(
      appBar: AppBar(title: const Text('حصن المسلم'), actions: [IconButton(icon: const Icon(Icons.settings), tooltip: 'الإعدادات',
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsPage(data: data, ordered: ordered, onSave: saveOrder))))]),
      body: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 8),
        const Text('أذكار الصباح والمساء', textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF0B5345))),
        const SizedBox(height: 6),
        const Text('أذكار الكتاب والسنة • يعمل بدون إنترنت', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 28),
        _choice('أذكار الصباح', '${data['morning']!.length} ذكرًا', Icons.wb_sunny_outlined, const Color(0xFFB7791F), morning,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReadingPage(title: 'أذكار الصباح', items: ordered('morning'))))),
        const SizedBox(height: 16),
        _choice('أذكار المساء', '${data['evening']!.length} ذكرًا', Icons.nightlight_round, const Color(0xFF0B5345), !morning,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReadingPage(title: 'أذكار المساء', items: ordered('evening'))))),
        const Spacer(),
        const Text('لإعادة ترتيب الأذكار بالسحب: من الإعدادات', textAlign: TextAlign.center, style: TextStyle(color: Colors.black45, fontSize: 13)),
      ])));
  }
  Widget _choice(String t, String sub, IconData icon, Color col, bool suggested, VoidCallback onTap) => Card(child: InkWell(
    borderRadius: BorderRadius.circular(18), onTap: onTap, child: Padding(padding: const EdgeInsets.all(24), child: Row(children: [
      CircleAvatar(radius: 30, backgroundColor: col.withValues(alpha: .12), child: Icon(icon, size: 32, color: col)),
      const SizedBox(width: 16),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        Text(sub, style: const TextStyle(color: Colors.black54)),
        if (suggested) const Text('المناسب لوقتك الآن', style: TextStyle(color: Color(0xFF0B5345), fontWeight: FontWeight.bold, fontSize: 13)),
      ])),
      const Icon(Icons.arrow_forward_ios, size: 18, color: Colors.black38),
    ]))));
}
class ReadingPage extends StatefulWidget {
  final String title; final List<Dhikr> items;
  const ReadingPage({super.key, required this.title, required this.items});
  @override State<ReadingPage> createState() => _ReadingState();
}
class _ReadingState extends State<ReadingPage> {
  late List<int> done; double fontSize = 21;
  @override void initState() { super.initState(); done = List.filled(widget.items.length, 0);
    prefGet('fontSize').then((v) { if (v != null && mounted) setState(() => fontSize = double.tryParse(v) ?? 21); }); }
  int get finished => [for (var i = 0; i < done.length; i++) if (done[i] >= widget.items[i].count) 1].length;
  void tap(int i) { if (done[i] >= widget.items[i].count) return; setState(() => done[i]++); HapticFeedback.selectionClick();
    if (done[i] >= widget.items[i].count) HapticFeedback.mediumImpact(); }
  @override Widget build(BuildContext context) {
    final total = widget.items.length;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), actions: [
        IconButton(icon: const Icon(Icons.text_decrease), tooltip: 'تصغير الخط', onPressed: () { setState(() => fontSize = (fontSize - 1).clamp(16, 30)); prefSet('fontSize', '$fontSize'); }),
        IconButton(icon: const Icon(Icons.text_increase), tooltip: 'تكبير الخط', onPressed: () { setState(() => fontSize = (fontSize + 1).clamp(16, 30)); prefSet('fontSize', '$fontSize'); }),
        IconButton(icon: const Icon(Icons.restart_alt), tooltip: 'تصفير العدادات', onPressed: () => setState(() => done = List.filled(total, 0))),
      ]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 4), child: Row(children: [
          Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(value: total == 0 ? 0 : finished / total, minHeight: 10, backgroundColor: Colors.black12))),
          const SizedBox(width: 12), Text('$finished / $total', style: const TextStyle(fontWeight: FontWeight.bold)),
        ])),
        if (finished == total && total > 0) const Padding(padding: EdgeInsets.all(8),
          child: Text('تقبل الله منك، أكملت الأذكار ✓', style: TextStyle(color: Color(0xFF0B5345), fontWeight: FontWeight.bold, fontSize: 17))),
        Expanded(child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: total, itemBuilder: (c, i) {
          final d = widget.items[i]; final isDone = done[i] >= d.count;
          return Card(margin: const EdgeInsets.only(bottom: 14), color: isDone ? const Color(0xFFE8F3EE) : Colors.white,
            child: InkWell(borderRadius: BorderRadius.circular(18), onTap: () => tap(i),
              child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [CircleAvatar(radius: 14, backgroundColor: const Color(0xFF0B5345).withValues(alpha: .1),
                  child: Text('${i + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0B5345)))),
                  const Spacer(), if (isDone) const Icon(Icons.check_circle, color: Color(0xFF0B5345))]),
                const SizedBox(height: 10),
                Text(d.text, style: TextStyle(fontSize: fontSize, height: 1.9)),
                if (d.virtue.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10),
                  child: Text(d.virtue, style: const TextStyle(color: Color(0xFF117A65), fontSize: 14))),
                const SizedBox(height: 14),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Chip(label: Text(d.countLabel)),
                  FilledButton.icon(onPressed: isDone ? null : () => tap(i),
                    icon: Icon(isDone ? Icons.check : Icons.touch_app_outlined, size: 18),
                    label: Text(isDone ? 'تم' : 'المتبقي ${d.count - done[i]}')),
                ]),
                if (d.count > 1) Padding(padding: const EdgeInsets.only(top: 10),
                  child: LinearProgressIndicator(value: done[i] / d.count, minHeight: 5, borderRadius: BorderRadius.circular(4))),
              ]))));
        })),
      ]));
  }
}
class SettingsPage extends StatelessWidget {
  final Map<String, List<Dhikr>> data; final List<Dhikr> Function(String) ordered; final Future<void> Function(String, List<Dhikr>) onSave;
  const SettingsPage({super.key, required this.data, required this.ordered, required this.onSave});
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('الإعدادات')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('إعادة ترتيب الأذكار', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text('اسحب الذكر من مقبض السحب لتغيير مكانه. الترتيب يُحفظ تلقائيًا ويظهر في صفحة القراءة. صفحة القراءة نفسها لا تقبل السحب حتى لا يتحرك ذكر بالخطأ أثناء التمرير.',
        style: TextStyle(color: Colors.black54, height: 1.6)),
      const SizedBox(height: 16),
      _tile(context, 'ترتيب أذكار الصباح', Icons.wb_sunny_outlined, 'morning'),
      const SizedBox(height: 10),
      _tile(context, 'ترتيب أذكار المساء', Icons.nightlight_round, 'evening'),
      const SizedBox(height: 20),
      OutlinedButton.icon(icon: const Icon(Icons.restore), label: const Text('استعادة الترتيب الأصلي'), onPressed: () async {
        await onSave('morning', data['morning']!); await onSave('evening', data['evening']!);
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت استعادة الترتيب الأصلي')));
      }),
    ]));
  Widget _tile(BuildContext c, String t, IconData icon, String sec) => Card(child: ListTile(
    leading: Icon(icon, color: const Color(0xFF0B5345)), title: Text(t, style: const TextStyle(fontWeight: FontWeight.bold)),
    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
    onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => ReorderPage(title: t, items: ordered(sec), onSave: (l) => onSave(sec, l))))));
}
class ReorderPage extends StatefulWidget {
  final String title; final List<Dhikr> items; final Future<void> Function(List<Dhikr>) onSave;
  const ReorderPage({super.key, required this.title, required this.items, required this.onSave});
  @override State<ReorderPage> createState() => _ReorderState();
}
class _ReorderState extends State<ReorderPage> {
  late List<Dhikr> items;
  @override void initState() { super.initState(); items = List.of(widget.items); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(widget.title)),
    body: ReorderableListView.builder(padding: const EdgeInsets.all(12), itemCount: items.length, buildDefaultDragHandles: false,
      onReorder: (oldI, newI) async {
        setState(() { if (newI > oldI) newI--; final it = items.removeAt(oldI); items.insert(newI, it); });
        await widget.onSave(items); HapticFeedback.selectionClick();
      },
      itemBuilder: (c, i) => Card(key: ValueKey(items[i].id), margin: const EdgeInsets.only(bottom: 8), child: ListTile(
        leading: CircleAvatar(radius: 14, child: Text('${i + 1}', style: const TextStyle(fontSize: 12))),
        title: Text(items[i].short, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, height: 1.5)),
        subtitle: Text(items[i].countLabel),
        trailing: ReorderableDragStartListener(index: i, child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.drag_handle, color: Colors.black45))),
      ))));
}
