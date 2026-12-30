import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'app.dart';
import 'commentary.dart';
import 'models.dart';
import 'widgets.dart' show tr2;

/// Start alerts are booked with Android, so they arrive with the app closed. Wickets and results are found while the app is open.
class Alerts with WidgetsBindingObserver {
  static final _n = FlutterLocalNotificationsPlugin();
  static bool ready = false;
  final AppState app;
  Timer? _t;
  final _seen = <String, (int, int, String)>{};
  bool _busy = false;
  Alerts(this.app);

  static Future<void> init(void Function(String id) open) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      tzdata.initializeTimeZones();
      await _n.initialize(settings: const InitializationSettings(android: AndroidInitializationSettings('ic_note')), onDidReceiveNotificationResponse: (r) { if (r.payload != null) open(r.payload!); });
      ready = true;
      final d = await _n.getNotificationAppLaunchDetails(), id = d?.notificationResponse?.payload;
      if (d?.didNotificationLaunchApp == true && id != null) open(id);
    } catch (e) { debugPrint('alerts: $e'); }
  }
  static Future<void> ask() async {
    if (!ready) return;
    try { await _n.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission(); } catch (_) {}
  }
  static const _details = NotificationDetails(android: AndroidNotificationDetails('scores', 'Scores', channelDescription: 'Match start, wickets and results', importance: Importance.high, priority: Priority.high, color: leather));

  void start() { WidgetsBinding.instance.addObserver(this); app.addListener(_soon); _arm(); }
  void stop() { WidgetsBinding.instance.removeObserver(this); app.removeListener(_soon); _t?.cancel(); }
  Timer? _d;
  void _soon() { _d?.cancel(); _d = Timer(const Duration(seconds: 1), book); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) { if (state == AppLifecycleState.resumed) _arm(); else if (state == AppLifecycleState.paused) _t?.cancel(); }
  void _arm() { _t?.cancel(); _t = Timer.periodic(const Duration(seconds: 25), (_) => look()); look(); book(); }

  static int _id(String s) => s.codeUnits.fold(7, (a, c) => (a * 31 + c) & 0x3fffffff);

  /// Books the start of every match the person follows, and drops the ones they no longer do.
  Future<void> book() async {
    if (!ready) return;
    try {
      final next = app.flag('al_start') ? (await app.source.matches(when: 'next')).where(app.wants).take(40).toList() : const <Match>[];
      final keep = {for (final m in next) _id('s${m.id}')};
      for (final p in await _n.pendingNotificationRequests()) if (!keep.contains(p.id)) await _n.cancel(id: p.id);
      for (final m in next) {
        final at = m.start.subtract(const Duration(minutes: 5));
        if (!at.isAfter(DateTime.now())) continue;
        await _n.zonedSchedule(id: _id('s${m.id}'), title: '${m.home.name} v ${m.away.name}', body: tr2(app, 'Starts in 5 minutes. ${m.league}', '5 minute mein shuru. ${m.league}'), scheduledDate: tz.TZDateTime.from(at, tz.UTC), notificationDetails: _details, androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, payload: m.id);
      }
    } catch (e) { debugPrint('book: $e'); }
  }

  /// Compares what is on now with the last look.
  Future<void> look() async {
    if (_busy) return;
    _busy = true;
    try {
      final live = (await app.source.matches(when: 'live')).where(app.wants).toList(), gone = _seen.keys.where((k) => !live.any((m) => m.id == k)).toList();
      if (gone.isNotEmpty) live.addAll((await app.source.matches(when: 'ids', ids: gone)));
      for (final m in live) for (final (t, b) in news(m)) if (ready) await _n.show(id: _id('n${m.id}'), title: t, body: b, notificationDetails: _details, payload: m.id);
    } catch (_) { /* no network: the next look catches up */ } finally { _busy = false; }
  }

  /// What is new in [m] since it was last seen. The first sight of a match is never news.
  List<(String, String)> news(Match m) {
    final i = m.now, was = _seen[m.id], now = (m.innings.length, i?.w ?? 0, m.status);
    if (m.done) _seen.remove(m.id); else _seen[m.id] = now;
    if (was == null) return const [];
    if (m.done && app.flag('al_result')) return [('${m.home.name} v ${m.away.name}', m.info.isEmpty ? tr2(app, 'Match over', 'Match khatam') : m.info)];
    if (i != null && !m.done && was.$1 == now.$1 && now.$2 > was.$2 && app.flag('al_wicket')) return [('Wicket! ${m.sideOf(i).name} ${i.r}/${i.w}', [if (i.o != null) '${i.o} ov', situation(m, app.ui)].where((e) => e.isNotEmpty).join(', '))];
    return const [];
  }
}
