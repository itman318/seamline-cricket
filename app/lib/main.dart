import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Badge;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'alerts.dart';
import 'app.dart';
import 'screens/home.dart';
import 'screens/leagues.dart';
import 'screens/match.dart';
import 'screens/more.dart';
import 'screens/pakistan.dart';
import 'screens/world.dart';

final navKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* { yield LicenseEntryWithLineBreaks(const ['Sofia Sans'], await rootBundle.loadString('assets/fonts/OFL.txt')); });
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final app = AppState(await SharedPreferences.getInstance());
  runApp(SeamlineApp(app));
  app.loadInfo();
  await Alerts.init((id) => navKey.currentState?.push(MaterialPageRoute(builder: (_) => MatchScreen(id))));
  Alerts(app).start();
}

class SeamlineApp extends StatelessWidget {
  final AppState app;
  final Widget? home;
  const SeamlineApp(this.app, {super.key, this.home});
  @override
  Widget build(BuildContext context) => App(state: app, child: Builder(builder: (c) {
        final a = App.of(c);
        return MaterialApp(
          title: 'Seamline', debugShowCheckedModeBanner: false, navigatorKey: navKey, theme: themeOf(Pal.day), darkTheme: themeOf(Pal.night), themeMode: a.theme, home: home ?? const Shell(),
          builder: (c, w) {
            final dark = Pal.of(c).dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent, systemNavigationBarContrastEnforced: false, statusBarIconBrightness: Brightness.light, systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark),
              child: MediaQuery.withClampedTextScaling(minScaleFactor: .9, maxScaleFactor: 1.3, child: w!),
            );
          },
        );
      }));
}

class Shell extends StatefulWidget {
  final int start;
  const Shell({super.key, this.start = 0});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late int at = widget.start;
  late final _open = {widget.start};
  void go(int i) => setState(() { at = i; _open.add(i); });
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final tabs = [HomeScreen(go), const WorldScreen(), const LeaguesScreen(), const PakistanScreen(), const MoreScreen()];
    final names = ['Live', 'World', 'Leagues', 'Pakistan', tr(context, 'More', 'Mazeed')];
    const icons = [(Icons.sports_cricket_outlined, Icons.sports_cricket), (Icons.public_outlined, Icons.public), (Icons.emoji_events_outlined, Icons.emoji_events), (Icons.stadium_outlined, Icons.stadium), (Icons.tune_outlined, Icons.tune)];
    return PopScope(canPop: at == 0, onPopInvokedWithResult: (did, _) { if (!did) go(0); }, child: Scaffold(
      body: Stack(children: [for (var i = 0; i < 5; i++) if (_open.contains(i)) Positioned.fill(child: Offstage(offstage: i != at, child: TickerMode(enabled: i == at, child: tabs[i])))]),
      bottomNavigationBar: Material(color: p.nav, child: Container(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: p.line))), padding: EdgeInsets.only(bottom: MediaQuery.viewPaddingOf(context).bottom),
        child: Row(children: [for (var i = 0; i < 5; i++) Expanded(child: Semantics(selected: i == at, button: true, child: InkWell(onTap: () => go(i), child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedOpacity(opacity: i == at ? 1 : 0, duration: const Duration(milliseconds: 180), child: Container(width: 30, height: 3, decoration: BoxDecoration(color: p.act, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(3))))),
          const SizedBox(height: 6), Icon(i == at ? icons[i].$2 : icons[i].$1, size: 25, color: i == at ? p.act : p.mu), const SizedBox(height: 2),
          Padding(padding: const EdgeInsets.fromLTRB(3, 0, 3, 8), child: FittedBox(fit: BoxFit.scaleDown, child: Text(names[i], style: st(13, i == at ? 800 : 600, i == at ? p.act : p.mu)))),
        ]))))]),
      )),
    ));
  }
}
