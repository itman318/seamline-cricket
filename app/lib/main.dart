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
              value: SystemUiOverlayStyle(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent, systemNavigationBarContrastEnforced: false, statusBarIconBrightness: dark ? Brightness.light : Brightness.dark, systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark),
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
    const icons = [Icons.home_rounded, Icons.public_rounded, Icons.emoji_events_rounded, Icons.location_on_rounded, Icons.menu_rounded];
    return PopScope(canPop: at == 0, onPopInvokedWithResult: (did, _) { if (!did) go(0); }, child: Scaffold(extendBody: true, body: Stack(children: [
      for (var i = 0; i < 5; i++) if (_open.contains(i)) Positioned.fill(child: Offstage(offstage: i != at, child: TickerMode(enabled: i == at, child: tabs[i]))),
      Positioned(left: 0, right: 0, bottom: 0, child: IgnorePointer(child: Container(height: 130 + MediaQuery.paddingOf(context).bottom, decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.bg.withValues(alpha: 0), p.bg.withValues(alpha: .92), p.bg], stops: const [0, .6, 1]))))),
      Positioned(left: 14, right: 14, bottom: 10 + MediaQuery.paddingOf(context).bottom, child: Container(
        padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: p.nav, borderRadius: BorderRadius.circular(34), border: Border.all(color: p.dark ? const Color(0x24FFFFFF) : const Color(0xFFD5CCDA)), boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 18, offset: Offset(0, 6))]),
        child: Row(children: [for (var i = 0; i < 5; i++) Expanded(child: Semantics(selected: i == at, button: true, child: Material(type: MaterialType.transparency, child: Ink(decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), gradient: i == at ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE23844), Color(0xFFB81D29)]) : null), child: InkWell(borderRadius: BorderRadius.circular(28), onTap: () => go(i), child: Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icons[i], size: 23, color: i == at ? Colors.white : p.mu), const SizedBox(height: 1), Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: FittedBox(fit: BoxFit.scaleDown, child: Text(names[i], style: st(12, i == at ? 700 : 600, i == at ? Colors.white : p.mu))))])))))))]),
      )),
    ])));
  }
}
