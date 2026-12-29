import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models.dart';

abstract class Source {
  Future<AppInfo> info();
  Future<List<Match>> matches({String when, String cat, String league, String team, String group, String search, List<String> ids});
  Future<Match?> match(String id);
  Future<List<League>> leagues();
  Future<List<Standing>> standings(String id);
}

class NoAnswer implements Exception {}

/// Reads our own PHP server. The provider's key never comes near the app.
class ApiSource implements Source {
  final Uri base;
  final http.Client client;
  ApiSource(String address, {http.Client? client}) : base = parse(address)!, client = client ?? http.Client();

  static Uri? parse(String s) {
    var t = s.trim().replaceAll(RegExp(r'/+$'), '');
    if (t.isEmpty) return null;
    if (!t.contains('://')) t = 'https://$t';
    final u = Uri.tryParse(t);
    return u == null || !const ['http', 'https'].contains(u.scheme) || !u.host.contains('.') || u.hasQuery || u.hasFragment || u.userInfo.isNotEmpty ? null : u;
  }

  Future<Map<String, dynamic>> _get(String path, [Map<String, String> q = const {}]) async {
    final clean = {for (final e in q.entries) if (e.value.isNotEmpty) e.key: e.value};
    final u = base.replace(path: '${base.path}/api/$path', queryParameters: clean.isEmpty ? null : clean);
    try {
      final r = await client.get(u, headers: const {'Accept': 'application/json'}).timeout(const Duration(seconds: 12));
      if (r.statusCode == 404) return const {};
      if (r.statusCode != 200) throw NoAnswer();
      final j = jsonDecode(utf8.decode(r.bodyBytes));
      if (j is! Map<String, dynamic>) throw NoAnswer();
      return j;
    } on NoAnswer { rethrow; } catch (_) { throw NoAnswer(); }
  }
  static List<T> _list<T>(dynamic v, T Function(Map<String, dynamic>) f) {
    final out = <T>[];
    if (v is List) for (final e in v) { if (e is Map<String, dynamic>) try { out.add(f(e)); } catch (_) { /* one bad row must not hide the rest */ } }
    return out;
  }

  @override
  Future<AppInfo> info() async { final j = await _get('config'); if (!j.containsKey('poll')) throw NoAnswer(); return AppInfo.from(j); }
  @override
  Future<List<Match>> matches({String when = 'live', String cat = '', String league = '', String team = '', String group = '', String search = '', List<String> ids = const []}) async =>
      _list((await _get('matches', {'when': when, 'cat': cat, 'league': league, 'team': team, 'grp': group, 'q': search, 'ids': ids.join(',')}))['matches'], Match.from);
  @override
  Future<Match?> match(String id) async { final m = (await _get('match/${Uri.encodeComponent(id)}'))['match']; return m is Map<String, dynamic> ? Match.from(m) : null; }
  @override
  Future<List<League>> leagues() async => _list((await _get('leagues'))['leagues'], League.from);
  @override
  Future<List<Standing>> standings(String id) async => _list((await _get('standings/${Uri.encodeComponent(id)}'))['rows'], Standing.from);
}
