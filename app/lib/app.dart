import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'commentary.dart';
import 'models.dart';
import 'sample.dart';
import 'source.dart';

/// A server address baked in at build time wins over nothing, and the More screen wins over it.
const builtInServer = String.fromEnvironment('SERVER');

class AppState extends ChangeNotifier {
  final SharedPreferences prefs;
  Source source;
  AppInfo info = const AppInfo();
  AppState(this.prefs, {Source? source}) : source = source ?? _pick(prefs);

  static Source _pick(SharedPreferences p) {
    final a = p.getString('server') ?? builtInServer;
    return ApiSource.parse(a) == null ? SampleSource() : ApiSource(a);
  }

  String get server => prefs.getString('server') ?? builtInServer;
  bool get sample => source is SampleSource || info.sample;

  Future<void> loadInfo() async {
    try { info = await source.info(); notifyListeners(); } catch (_) { /* keeps the last one */ }
  }
  Future<void> setServer(String s) async {
    await prefs.setString('server', s.trim());
    source = _pick(prefs);
    info = const AppInfo();
    notifyListeners();
    await loadInfo();
  }

  ThemeMode get theme => ThemeMode.values[(prefs.getInt('theme') ?? 2).clamp(0, 2)];
  set theme(ThemeMode t) => _put(() => prefs.setInt('theme', t.index));
  /// The app speaks English for now. The Roman Urdu words stay in the code; turning this on brings the two pickers back.
  static const languages = false;
  Lang get ui => languages && prefs.getString('ui') == 'ur' ? Lang.ur : Lang.en;
  set ui(Lang l) => _put(() => prefs.setString('ui', l.name));
  Lang get com => !languages || prefs.getString('com') == 'en' ? Lang.en : Lang.ur;
  set com(Lang l) => _put(() => prefs.setString('com', l.name));

  bool flag(String k, [bool d = true]) => prefs.getBool(k) ?? d;
  void setFlag(String k, bool v) => _put(() => prefs.setBool(k, v));
  Set<String> _set(String k) => (prefs.getStringList(k) ?? const []).toSet();
  Set<String> get teams => _set('teams');
  Set<String> get leagues => _set('leagues');
  Set<String> get bells => _set('bells');
  void toggle(String k, String v) {
    final s = _set(k);
    s.contains(v) ? s.remove(v) : s.add(v);
    _put(() => prefs.setStringList(k, s.toList()));
  }

  bool wants(Match m) => bells.contains(m.id) || teams.contains(m.home.name) || teams.contains(m.away.name) || (m.home.group == 'men' && (teams.contains(m.home.country) || teams.contains(m.away.country))) || leagues.contains(m.leagueId);
  void _put(Future<bool> Function() f) { f(); notifyListeners(); }
}

class App extends InheritedNotifier<AppState> {
  const App({super.key, required AppState state, required super.child}) : super(notifier: state);
  static AppState of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<App>()!.notifier!;
  static AppState read(BuildContext c) => c.getInheritedWidgetOfExactType<App>()!.notifier!;
}

/// Interface text in the chosen language.
String tr(BuildContext c, String en, String ur) => App.of(c).ui == Lang.ur ? ur : en;

/// Pavilion colours: deep green, cricket whites, brass. Red is kept for live and wickets, blue for fours, brass for sixes.
class Pal extends ThemeExtension<Pal> {
  final Color bg, card, chip, line, tx, mu, dim, nav, band, act, onAct;
  final bool dark;
  const Pal({required this.bg, required this.card, required this.chip, required this.line, required this.tx, required this.mu, required this.dim, required this.nav, required this.band, required this.act, required this.onAct, required this.dark});
  static const night = Pal(bg: Color(0xFF071F19), card: Color(0xFF0E3028), chip: Color(0xFF1B463B), line: Color(0xFF214E42), tx: Color(0xFFF8F5EA), mu: Color(0xFFA9C7BA), dim: Color(0xFF6F9484), nav: Color(0xFF0B2921), band: Color(0xFF0C3A2D), act: brass, onAct: Color(0xFF1E1600), dark: true);
  static const day = Pal(bg: Color(0xFFEDF2ED), card: Color(0xFFFFFFFF), chip: Color(0xFFDDE7DF), line: Color(0xFFD5E0D7), tx: Color(0xFF0B2A21), mu: Color(0xFF456055), dim: Color(0xFF6B857A), nav: Color(0xFFFFFFFF), band: Color(0xFF0C4636), act: Color(0xFF0C5A43), onAct: Colors.white, dark: false);

  /// What goes on a solid colour: a page header, a league, a team.
  factory Pal.on(Color c) {
    final ink = inkOn(c), light = ink == Colors.white;
    return Pal(bg: c, card: c, chip: ink.withValues(alpha: .16), line: ink.withValues(alpha: .25), tx: ink, mu: ink.withValues(alpha: .88), dim: ink.withValues(alpha: .6), nav: c, band: c, act: ink, onAct: c, dark: light);
  }
  static Pal of(BuildContext c) => Theme.of(c).extension<Pal>()!;
  @override
  Pal copyWith() => this;
  @override
  Pal lerp(Pal? o, double t) => t < .5 || o == null ? this : o;
}

const cherry = Color(0xFFD42A36), brass = Color(0xFFF4C24C), sky = Color(0xFF1D6FC2), ivory = Color(0xFFF6EFDC), darkInk = Color(0xFF08201A);
const gold = brass;
Color liveInk(Pal p) => p.dark ? const Color(0xFFFF8A86) : const Color(0xFFB81F2B);
Color goldInk(Pal p) => p.dark ? brass : const Color(0xFF7A5300);

double contrast(Color a, Color b) { final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05; return x > y ? x / y : y / x; }
Color inkOn(Color c) => contrast(c, Colors.white) >= 4.5 || contrast(c, Colors.white) >= contrast(c, darkInk) ? Colors.white : darkInk;

ThemeData themeOf(Pal p) {
  final b = p.dark ? Brightness.dark : Brightness.light;
  return ThemeData(
    brightness: b, useMaterial3: true, fontFamily: 'Sofia', scaffoldBackgroundColor: p.bg, extensions: [p],
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0C5A43), brightness: b, primary: p.act, onPrimary: p.onAct, surface: p.bg, onSurface: p.tx),
    splashFactory: InkSparkle.splashFactory,
    textTheme: Typography.material2021(platform: TargetPlatform.android).white.apply(fontFamily: 'Sofia', bodyColor: p.tx, displayColor: p.tx),
    snackBarTheme: SnackBarThemeData(backgroundColor: const Color(0xFFF8F5EA), contentTextStyle: const TextStyle(fontFamily: 'Sofia', fontSize: 15, fontWeight: FontWeight.w700, color: darkInk), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
  );
}

TextStyle st(double s, int w, Color c, {String f = 'Sofia', double? h}) => TextStyle(fontFamily: f, fontSize: s, fontWeight: FontWeight.values[w ~/ 100 - 1], color: c, height: h, fontFeatures: const [FontFeature.tabularFigures()]);

/// Scoreboard type: tall, tight and heavy.
TextStyle hd(double s, Color c, {int w = 800, double h = .95}) => st(s, w, c, f: 'SofiaX', h: h);

/// Loads something, keeps it fresh while it can be seen, and keeps the last good answer when the network is gone.
class Fresh<T> extends StatefulWidget {
  final Future<T> Function(Source s) load;
  final int? every;
  final Widget Function(BuildContext c, T? data, bool failed, Future<void> Function() again) builder;
  const Fresh({super.key, required this.load, this.every, required this.builder});
  @override
  State<Fresh<T>> createState() => _FreshState<T>();
}

class _FreshState<T> extends State<Fresh<T>> with WidgetsBindingObserver {
  T? data;
  bool failed = false, busy = false, shown = true;
  Timer? timer;
  Source? from;
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); }
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = App.of(context).source, vis = TickerMode.valuesOf(context).enabled;
    if (!identical(s, from)) { from = s; data = null; failed = false; busy = false; go(); }
    else if (vis && !shown) go();
    shown = vis;
    arm();
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) { if (s == AppLifecycleState.resumed && shown) go(); arm(s == AppLifecycleState.resumed); }
  void arm([bool on = true]) {
    timer?.cancel();
    if (widget.every == null || !on || !shown) return;
    timer = Timer.periodic(Duration(seconds: widget.every!.clamp(5, 600)), (_) => go());
  }
  Future<void> go() async {
    if (busy) return;
    busy = true;
    final s = from!;
    try { final d = await widget.load(s); if (mounted && identical(s, from)) setState(() { data = d; failed = false; }); }
    catch (_) { if (mounted && identical(s, from)) setState(() => failed = true); }
    finally { busy = false; }
  }
  @override
  void dispose() { timer?.cancel(); WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override
  Widget build(BuildContext context) => widget.builder(context, data, failed, go);
}
