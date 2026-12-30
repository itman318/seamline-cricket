import 'dart:async';
import 'package:flutter/material.dart' hide Badge;
import '../app.dart';
import '../models.dart';
import '../widgets.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final c = TextEditingController();
  Timer? wait;
  List<Match>? found;
  bool bad = false;
  int turn = 0;
  void typed(String _) { wait?.cancel(); wait = Timer(const Duration(milliseconds: 350), run); }
  Future<void> run() async {
    final q = c.text.trim(), n = ++turn;
    if (q.length < 2) { setState(() { found = null; bad = false; }); return; }
    try {
      final r = await App.read(context).source.matches(when: 'all', search: q);
      if (mounted && n == turn) setState(() { found = r; bad = false; });
    } catch (_) { if (mounted && n == turn) setState(() => bad = true); }
  }
  @override
  void dispose() { wait?.cancel(); c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Column(children: [
      Band(child: Builder(builder: (context) { final p = Pal.of(context); return Padding(padding: const EdgeInsets.fromLTRB(12, 10, 16, 12), child: Row(children: [
        RoundButton(Icons.arrow_back_rounded, tr(context, 'Back', 'Wapas'), () => Navigator.of(context).pop()), const SizedBox(width: 10),
        Expanded(child: TextField(controller: c, autofocus: true, onChanged: typed, onSubmitted: (_) => run(), textInputAction: TextInputAction.search, style: st(17, 600, p.tx), cursorColor: p.tx, decoration: InputDecoration(hintText: tr(context, 'Team or league', 'Team ya league'), hintStyle: st(17, 500, p.mu), filled: true, fillColor: p.chip, contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)))),
      ])); })),
      Expanded(child: ListView(padding: EdgeInsets.only(top: 14, bottom: 20 + MediaQuery.paddingOf(context).bottom), children: [
        if (bad) Offline(run)
        else if (found == null) Note(Icons.search_rounded, tr(context, 'Find a match', 'Match dhoondein'), tr(context, 'Type a country, a team or a league.', 'Mulk, team ya league ka naam likhein.'))
        else if (found!.isEmpty) Note(Icons.search_off_rounded, tr(context, 'Nothing found', 'Kuch nahi mila'), tr(context, 'Try a shorter name.', 'Chhota naam likh kar dekhein.'))
        else for (final m in found!) MatchCard(m),
      ])),
    ]));
  }
}
