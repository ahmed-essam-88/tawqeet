import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ui.dart';

const _accent = Color(0xFF818CF8);

void main() => runApp(const TawqeetApp());

class TawqeetApp extends StatelessWidget {
  const TawqeetApp({super.key});
  @override
  Widget build(BuildContext context) =>
      MaterialApp(debugShowCheckedModeBanner: false, theme: appTheme(_accent), home: const Home());
}

class City {
  City(this.name, this.offset);
  String name;
  double offset;
  Map<String, dynamic> toJson() => {'n': name, 'o': offset};
  static City from(Map<String, dynamic> j) => City(j['n'] as String, (j['o'] as num).toDouble());
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool ar = false;
  List<City> cities = [];
  Timer? tick;
  DateTime now = DateTime.now();
  S get s => S(ar);

  @override
  void initState() {
    super.initState();
    _load();
    tick = Timer.periodic(const Duration(seconds: 20), (_) => setState(() => now = DateTime.now()));
  }

  @override
  void dispose() {
    tick?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('tawqeet.cities');
    setState(() {
      ar = p.getBool('tawqeet.ar') ?? false;
      cities = raw == null
          ? <City>[]
          : (jsonDecode(raw) as List).map((e) => City.from(e as Map<String, dynamic>)).toList();
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('tawqeet.cities', jsonEncode(cities.map((c) => c.toJson()).toList()));
  }

  Future<void> _add() async {
    final name = TextEditingController();
    final off = TextEditingController(text: '0');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: const Color(0xFF11141F),
          title: Text(s.t('New city', 'مدينة جديدة')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: InputDecoration(labelText: s.t('City', 'المدينة'))),
            const SizedBox(height: 10),
            TextField(
                controller: off,
                keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                decoration: InputDecoration(
                    labelText: s.t('Hours ahead of you', 'كام ساعة قبل ساعتك'),
                    hintText: '3 or -2')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('Cancel', 'إلغاء'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('Add', 'إضافة'))),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    final o = double.tryParse(off.text.trim().replaceAll(',', '.')) ?? 0;
    setState(() => cities.add(City(name.text.trim(), o)));
    _save();
  }

  String _clock(double offset) {
    final t = now.add(Duration(minutes: (offset * 60).round()));
    return '${two(t.hour)}:${two(t.minute)}';
  }

  String _dayPart(double offset) {
    final t = now.add(Duration(minutes: (offset * 60).round()));
    if (t.hour >= 9 && t.hour < 21) return 'ok';
    if (t.hour >= 7 && t.hour < 23) return 'maybe';
    return 'no';
  }

  @override
  Widget build(BuildContext context) {
    return Screen(
      title: 'TAWQEET',
      accent: _accent,
      ar: ar,
      onLang: () {
        setState(() => ar = !ar);
        SharedPreferences.getInstance().then((p) => p.setBool('tawqeet.ar', ar));
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          Text(s.t('Is it a good time there?', 'الوقت مناسب عندهم؟'),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.15)),
          const SizedBox(height: 6),
          Text(
              s.t('Add the cities your family and friends are in. The app keeps their clock and says when calling is fair.',
                  'ضيف مدن أهلك وأصحابك. التطبيق بيحفظ ساعاتهم ويقولك إمتى مناسب تكلمهم.'),
              style: const TextStyle(color: Color(0xFF9AA3B8), height: 1.5)),
          const SizedBox(height: 16),
          Panel(
            accent: _accent,
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Label(s.t('Here', 'عندك'), accent: _accent),
                  const SizedBox(height: 8),
                  Big(text: _clock(0), size: 30),
                ]),
              ),
              Text(iso(now), style: const TextStyle(color: Color(0xFF9AA3B8), fontSize: 12)),
            ]),
          ),
          const SizedBox(height: 16),
          Solid(label: s.t('Add a city', 'ضيف مدينة'), accent: _accent, icon: Icons.add_location_alt_outlined, onTap: _add),
          const SizedBox(height: 20),
          if (cities.isEmpty)
            Panel(
                child: Text(s.t('No cities yet.', 'مفيش مدن لسه.'),
                    style: const TextStyle(color: Color(0xFF9AA3B8)))),
          ...cities.map((c) {
            final state = _dayPart(c.offset);
            final color = state == 'ok'
                ? const Color(0xFF4ADE80)
                : (state == 'maybe' ? const Color(0xFFFBBF24) : const Color(0xFFF87171));
            final word = state == 'ok'
                ? s.t('good time to call', 'وقت مناسب للاتصال')
                : (state == 'maybe'
                    ? s.t('early or late there', 'بدري أو متأخر عندهم')
                    : s.t('do not call now', 'متكلمش دلوقتي'));
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      const SizedBox(height: 4),
                      Text(word, style: TextStyle(color: color, fontSize: 12)),
                    ]),
                  ),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(_clock(c.offset),
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.0)),
                    const SizedBox(height: 4),
                    Text('${c.offset >= 0 ? '+' : ''}${c.offset.toStringAsFixed(c.offset % 1 == 0 ? 0 : 1)} h',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF6E778C))),
                  ]),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF6E778C)),
                    onPressed: () {
                      setState(() => cities.remove(c));
                      _save();
                    },
                  ),
                ]),
              ),
            );
          }),
        ],
      ),
    );
  }
}
