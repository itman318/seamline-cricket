import 'package:flutter/material.dart' hide Badge;
import '../alerts.dart';
import '../app.dart';
import '../art.dart';
import '../commentary.dart';
import '../flags.dart';
import '../source.dart';
import '../widgets.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), a = App.of(context), names = a.teams.toList()..sort();
    Widget group(String t, List<Widget> c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Heading(t), Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Panel(pad: const EdgeInsets.symmetric(vertical: 6), child: Column(children: c)))]);
    Widget pick<T>(String t, List<(T, String)> o, T at, ValueChanged<T> f) => Padding(padding: const EdgeInsets.fromLTRB(16, 9, 16, 9), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: st(16, 400, p.tx)), const SizedBox(height: 9), Segments<T>(o, at, f)]));
    Widget sw(String k, String t, String s) => SwitchListTile(value: a.flag(k), onChanged: (v) async { a.setFlag(k, v); if (v) await Alerts.ask(); }, title: Text(t, style: st(16, 400, p.tx)), subtitle: Text(s, style: st(14, 400, p.mu)), activeThumbColor: p.bg, activeTrackColor: p.tx, inactiveThumbColor: p.mu, inactiveTrackColor: p.chip, contentPadding: const EdgeInsets.symmetric(horizontal: 16));
    return Column(children: [PageTop(tr(context, 'More', 'Mazeed')), Expanded(child: ListView(padding: const EdgeInsets.only(bottom: navSpace), children: [
      group(AppState.languages ? tr(context, 'Look and language', 'Look aur zubaan') : 'Look', [
        pick<ThemeMode>('Theme', [(ThemeMode.dark, 'Dark'), (ThemeMode.light, 'Light'), (ThemeMode.system, tr(context, 'Auto', 'Phone wali'))], a.theme, (v) => a.theme = v),
        if (AppState.languages) pick<Lang>('Commentary', const [(Lang.ur, 'Roman Urdu'), (Lang.en, 'English')], a.com, (v) => a.com = v),
        if (AppState.languages) pick<Lang>(tr(context, 'App language', 'App ki zubaan'), const [(Lang.en, 'English'), (Lang.ur, 'Roman Urdu')], a.ui, (v) => a.ui = v),
      ]),
      group('Alerts', [
        sw('al_start', tr(context, 'Match start', 'Match shuru'), tr(context, 'Comes even when the app is closed', 'App band ho tab bhi aata hai')),
        sw('al_wicket', 'Wickets', tr(context, 'While the app is open', 'Jab app khuli ho')),
        sw('al_result', tr(context, 'Results', 'Nateeja'), tr(context, 'While the app is open', 'Jab app khuli ho')),
      ]),
      group(tr(context, 'Teams you follow', 'Aap ki teams'), [
        if (names.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text(tr(context, 'Open a country in World and tap Follow.', 'World mein mulk kholein aur Follow dabayein.'), style: st(15, 400, p.mu))),
        for (final n in names) ListTile(leading: Badge(n, countryOf(n), size: 28), title: Text(n, style: st(16, 400, p.tx)), trailing: IconButton(tooltip: tr(context, 'Unfollow', 'Hatayein'), icon: Icon(Icons.close_rounded, color: p.mu), onPressed: () => a.toggle('teams', n))),
      ]),
      group('Scores', [ListTile(leading: Icon(Icons.dns_outlined, color: p.mu), title: Text(tr(context, 'Score server', 'Scores ka server'), style: st(16, 400, p.tx)), subtitle: Text(a.source is ApiSource ? a.server : tr(context, 'Sample scores inside the app', 'App ke andar farzi scores'), maxLines: 2, overflow: TextOverflow.ellipsis, style: st(14, 400, p.mu)), trailing: Icon(Icons.chevron_right_rounded, color: p.mu), onTap: () => showDialog<void>(context: context, builder: (_) => const ServerDialog()))]),
      Padding(padding: const EdgeInsets.all(24), child: Column(children: [const Logo(size: 34), const SizedBox(height: 8), Text('${a.info.name} 1.2.1', style: st(14, 400, p.mu)), TextButton(onPressed: () => showLicensePage(context: context, applicationName: a.info.name, applicationVersion: '1.2.1'), child: Text(tr(context, 'Licences', 'Licences'), style: st(14, 400, p.mu)))])),
    ]))]);
  }
}

class Segments<T> extends StatelessWidget {
  final List<(T, String)> items;
  final T at;
  final ValueChanged<T> onPick;
  const Segments(this.items, this.at, this.onPick, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(padding: const EdgeInsets.all(3), decoration: BoxDecoration(color: p.chip, borderRadius: BorderRadius.circular(12)), child: Row(children: [
      for (final (v, t) in items) Expanded(child: Semantics(selected: v == at, button: true, child: Material(color: v == at ? p.bg : Colors.transparent, borderRadius: BorderRadius.circular(10), child: InkWell(borderRadius: BorderRadius.circular(10), onTap: () => onPick(v), child: Container(constraints: const BoxConstraints(minHeight: 42), alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 6), child: Text(t, textAlign: TextAlign.center, style: st(15, v == at ? 500 : 400, v == at ? p.tx : p.mu))))))),
    ]));
  }
}

class ServerDialog extends StatefulWidget {
  const ServerDialog({super.key});
  @override
  State<ServerDialog> createState() => _ServerDialogState();
}

class _ServerDialogState extends State<ServerDialog> {
  late final c = TextEditingController(text: App.read(context).server);
  String? err;
  bool busy = false;
  @override
  void dispose() { c.dispose(); super.dispose(); }
  Future<void> save() async {
    final a = App.read(context), t = c.text.trim();
    if (t.isNotEmpty) {
      if (ApiSource.parse(t) == null) { setState(() => err = tr2(a, 'Write it like scores.example.com', 'Aise likhein: scores.example.com')); return; }
      setState(() { busy = true; err = null; });
      try { await ApiSource(t).info(); } catch (_) { if (mounted) setState(() { busy = false; err = tr2(a, 'No score server answered there', 'Is address par score server nahi mila'); }); return; }
    }
    await a.setServer(t);
    if (mounted) Navigator.of(context).pop();
  }
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return AlertDialog(backgroundColor: p.card, title: Text(tr(context, 'Score server', 'Scores ka server'), style: st(20, 500, p.tx)), content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(tr(context, 'The address shown in your admin panel. Leave it empty for sample scores.', 'Admin panel mein likha address. Khali chhorein to farzi scores chalenge.'), style: st(15, 400, p.mu, h: 1.35)), const SizedBox(height: 14),
      TextField(controller: c, keyboardType: TextInputType.url, autocorrect: false, style: st(16, 400, p.tx), decoration: InputDecoration(errorText: err, errorMaxLines: 3, filled: true, fillColor: p.chip, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
    ]), actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr(context, 'Cancel', 'Rehne dein'), style: st(15, 400, p.mu))), FilledButton(onPressed: busy ? null : save, child: Text(busy ? '...' : 'Save', style: st(15, 400, p.bg)))]);
  }
}
