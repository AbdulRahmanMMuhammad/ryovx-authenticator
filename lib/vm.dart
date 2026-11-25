import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'l10n.dart';

String prettyService(String raw) {
  var v = raw.trim();
  if (v.isEmpty) return v;
  if (!v.contains(' ') && !v.contains('@') && v.contains('.')) {
    var h = v.replaceFirst(RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://'), '');
    h = h.split(RegExp(r'[/?#:]')).first;
    final parts = h.split('.').where((e) => e.isNotEmpty).toList();
    if (parts.length >= 2) {
      const second = {'co', 'com', 'org', 'net', 'gov', 'edu', 'ac'};
      var i = parts.length - 2;
      if (i > 0 && second.contains(parts[i]) && parts.last.length == 2) i--;
      v = parts[i];
    }
  }
  return v[0].toUpperCase() + v.substring(1);
}

class Item {
  final String id, issuer, name, type;
  final List<String> tags;
  const Item(
    this.id,
    this.issuer,
    this.name,
    this.type, [
    this.tags = const [],
  ]);
  String get title => prettyService(issuer.isEmpty ? name : issuer);
  String get subtitle => issuer.isEmpty ? '' : name;
  String get display => issuer.isEmpty ? title : '$title ($name)';
}

class CodeInfo {
  final String code;
  final int left, period;
  const CodeInfo(this.code, this.left, this.period);
}

class Vm extends ChangeNotifier {
  static const _c = MethodChannel('ryovx/core');
  final navKey = GlobalKey<NavigatorState>();
  bool locked = true,
      secure = true,
      vaultError = false,
      prompting = false,
      confirmReset = false,
      importReady = false;
  String theme = 'system',
      lang = 'system',
      lockMode = 'device',
      reauth = 'on',
      icons = 'on',
      onboarded = 'no',
      consent = 'no';
  List<String> customTags = [];
  String query = '', filter = '';
  String view = 'list', openSvc = '';
  final Set<String> selected = {};
  int waitSeconds = 0;
  bool ready = false, openTransfer = false;
  List<Item> items = [];
  Map<String, CodeInfo> codes = {};
  String? message;
  Timer? _timer;

  Vm() {
    _c.setMethodCallHandler(_onCall);
  }

  String get code =>
      L.resolve(lang, PlatformDispatcher.instance.locale.languageCode);
  L get l => L(code);
  ThemeMode get themeMode => theme == 'light'
      ? ThemeMode.light
      : theme == 'dark'
      ? ThemeMode.dark
      : ThemeMode.system;
  bool get pwMode => lockMode == 'password';
  bool get noLock => lockMode == 'none';

  Future<void> chooseNone() async {
    if (await _c.invokeMethod('chooseNone') == true) {
      lockMode = 'none';
      secure = true;
      await unlock();
    } else {
      say(l.t('nolock_stuck'));
    }
  }

  Future<void> retryVault() async {
    vaultError = false;
    locked = true;
    notifyListeners();
    await unlock();
  }

  bool get selecting => selected.isNotEmpty;
  static const defaultTags = ['work', 'personal', 'finance', 'social', 'games'];
  String tagLabel(String t) => defaultTags.contains(t) ? l.t('tag_$t') : t;
  List<String> get allTags => [
    ...defaultTags,
    ...customTags.where((t) => !defaultTags.contains(t)),
    ...{for (final i in items) ...i.tags}
        .where((t) => !defaultTags.contains(t) && !customTags.contains(t)),
  ];

  bool _matches(Item i) {
    final q = query.trim().toLowerCase();
    final svc = i.title.toLowerCase().contains(q);
    final acc =
        i.name.toLowerCase().contains(q) || i.issuer.toLowerCase().contains(q);
    final okQ = q.isEmpty || (svc || acc);
    final okT = filter.isEmpty || i.tags.contains(filter.substring(2));
    return okQ && okT;
  }

  List<Item> get visible => [
    for (final i in items)
      if (_matches(i) && (openSvc.isEmpty || i.title == openSvc)) i,
  ];

  Map<String, Map<String, String>> svc = {};
  String legacySvc = '';
  static String svcKey(String s) => s.trim().toLowerCase();

  void _loadSvc(String raw) {
    final out = <String, Map<String, String>>{};
    try {
      final d = jsonDecode(raw.isEmpty ? '{}' : raw);
      if (d is Map) {
        for (final e in d.entries) {
          final v = e.value;
          if (v is Map && (v['n'] as String?)?.isNotEmpty == true) {
            out[e.key as String] = {
              'n': v['n'] as String,
              'd': (v['d'] as String?) ?? '',
              'l': (v['l'] as String?) ?? '',
            };
          }
        }
      }
    } catch (_) {}
    svc = out;
  }

  Future<bool> saveService(String name, String desc, String logo) async {
    final n = prettyService(name.trim());
    final m = Map<String, Map<String, String>>.from(svc);
    m[svcKey(n)] = {'n': n, 'd': desc.trim(), 'l': logo};
    final r = await _c.invokeMethod('setServices', {'svc': jsonEncode(m)});
    if (r is Map && r['ok'] == true) {
      svc = m;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> loadServices() async {
    final r = await _c.invokeMethod('getServices');
    if (r is! Map || r['ok'] != true) return;
    _loadSvc((r['svc'] as String?) ?? '');
    if (legacySvc.isNotEmpty) {
      final old = legacySvc;
      final cur = Map<String, Map<String, String>>.from(svc);
      final before = cur.length;
      final prev = svc;
      svc = {};
      _loadSvc(old);
      final legacy = svc;
      svc = prev;
      for (final e in legacy.entries) {
        cur.putIfAbsent(e.key, () => e.value);
      }
      var ok = true;
      if (cur.length != before) {
        final w = await _c.invokeMethod('setServices', {
          'svc': jsonEncode(cur),
        });
        ok = w is Map && w['ok'] == true;
      }
      if (ok) {
        await _c.invokeMethod('setPref', {'key': 'svc', 'value': ''});
        legacySvc = '';
        final r2 = await _c.invokeMethod('getServices');
        if (r2 is Map) _loadSvc((r2['svc'] as String?) ?? '');
      }
    }
  }

  Future<String?> pickLogo() async {
    final r = await _c.invokeMethod('pickLogo');
    if (r is Map && r['ok'] == true) return r['png'] as String;
    return null;
  }

  Map<String, List<Item>> get serviceGroups {
    final m = <String, List<Item>>{};
    for (final i in items) {
      if (_matches(i)) m.putIfAbsent(i.title, () => []).add(i);
    }
    if (query.trim().isEmpty && filter.isEmpty) {
      for (final s in svc.values) {
        final has = m.keys.any((k) => svcKey(k) == svcKey(s['n']!));
        if (!has) m[s['n']!] = [];
      }
    }
    final keys = m.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return {for (final k in keys) k: m[k]!};
  }

  void setView(String m) {
    view = m;
    openSvc = '';
    setPref('view', m);
  }

  void openService(String s) {
    openSvc = s;
    notifyListeners();
  }

  Future<void> deleteTag(String t) async {
    for (final i in items.where((e) => e.tags.contains(t))) {
      await setTags([i.id], i.tags.where((x) => x != t).toList(), 'set');
    }
    await saveCustomTags(customTags.where((x) => x != t).toList());
    if (filter == 't:$t') filter = '';
    notifyListeners();
  }

  void setQuery(String q) {
    query = q;
    notifyListeners();
  }

  void setFilter(String f) {
    filter = filter == f ? '' : f;
    notifyListeners();
  }

  void toggle(String id) {
    selected.contains(id) ? selected.remove(id) : selected.add(id);
    notifyListeners();
  }

  void selectAll() {
    selected.addAll(visible.map((e) => e.id));
    notifyListeners();
  }

  void clearSel() {
    selected.clear();
    notifyListeners();
  }

  Locale? get locale => L.supported.contains(lang) ? Locale(lang) : null;

  Future<dynamic> _onCall(MethodCall m) async {
    switch (m.method) {
      case 'locked':
        _lockLocal();
      case 'exported':
        say(
          l.t(
            m.arguments == true
                ? 'export_done'
                : m.arguments == 'cancel'
                ? 'export_cancel'
                : 'export_fail',
          ),
        );
      case 'picked':
        if (m.arguments == 'ok') {
          importReady = true;
          notifyListeners();
        } else {
          say(l.t(m.arguments == 'big' ? 'import_big' : 'import_fail'));
        }
    }
  }

  void _lockLocal() {
    locked = true;
    items = [];
    codes = {};
    selected.clear();
    query = '';
    filter = '';
    confirmReset = false;
    _timer?.cancel();
    navKey.currentState?.popUntil((r) => r.isFirst);
    notifyListeners();
  }

  void ui() => notifyListeners();

  void say(String? m) {
    message = m;
    notifyListeners();
  }

  Future<void> init() async {
    final p = Map<String, dynamic>.from(await _c.invokeMethod('getPrefs'));
    theme = p['theme'] as String;
    lang = p['lang'] as String;
    lockMode = (p['lock'] as String?) ?? 'device';
    reauth = (p['reauth'] as String?) ?? 'on';
    icons = (p['icons'] as String?) ?? 'on';
    onboarded = (p['onboarded'] as String?) ?? 'no';
    consent = (p['consent'] as String?) ?? 'no';
    view = (p['view'] as String?) ?? 'list';
    legacySvc = (p['svc'] as String?) ?? '';
    customTags = ((p['tags'] as String?) ?? '')
        .split('\n')
        .where((e) => e.isNotEmpty)
        .toList();
    importReady = await _c.invokeMethod('hasImport') == true;
    ready = true;
    notifyListeners();
    if (onboarded == 'yes') await unlock();
  }

  Future<void> setPref(String key, String value) async {
    if (key == 'theme') theme = value;
    if (key == 'lang') lang = value;
    if (key == 'reauth') reauth = value;
    if (key == 'icons') icons = value;
    if (key == 'onboarded') onboarded = value;
    if (key == 'consent') consent = value;
    if (key == 'tags')
      customTags = value.split('\n').where((e) => e.isNotEmpty).toList();
    await _c.invokeMethod('setPref', {'key': key, 'value': value});
    notifyListeners();
  }

  Future<String?> unlockPw(String pw) async {
    if (prompting) return null;
    prompting = true;
    final r = Map<String, dynamic>.from(
      await _c.invokeMethod('unlock', {'pw': pw}),
    );
    prompting = false;
    waitSeconds = (r['wait'] as num?)?.toInt() ?? 0;
    if (r['ok'] == true) {
      vaultError = r['vaultError'] == true;
      locked = false;
      await refresh();
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
      notifyListeners();
      return null;
    }
    notifyListeners();
    return r['err'] == 'wait'
        ? '${l.t('pw_wait')} ${l.n('seconds_n', waitSeconds)}'
        : l.t('pw_bad');
  }

  Future<void> unlock() async {
    if (prompting) return;
    final st = Map<String, dynamic>.from(await _c.invokeMethod('status'));
    secure = st['secure'] == true;
    lockMode = (st['mode'] as String?) ?? lockMode;
    waitSeconds = (st['wait'] as num?)?.toInt() ?? 0;
    if (pwMode) {
      locked = true;
      notifyListeners();
      return;
    }
    if (!secure) {
      locked = true;
      notifyListeners();
      return;
    }
    prompting = true;
    final r = Map<String, dynamic>.from(
      await _c.invokeMethod('unlock', {'title': l.t('unlock_prompt')}),
    );
    prompting = false;
    if (r['ok'] == true) {
      vaultError = r['vaultError'] == true;
      locked = false;
      await refresh();
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    } else if (r['err'] != null && r['err'] != 'nolock') {
      message = r['err'] as String;
    }
    notifyListeners();
  }

  Future<void> refresh() async {
    final l1 = await _c.invokeMethod('list') as List;
    items = [
      for (final e in l1)
        Item(
          e['id'],
          e['issuer'],
          e['name'],
          e['type'],
          List<String>.from((e['tags'] as List?) ?? const []),
        ),
    ];
    await loadServices();
    selected.removeWhere((id) => !items.any((i) => i.id == id));
    if (filter.startsWith('t:') &&
        !items.any((i) => i.tags.contains(filter.substring(2))))
      filter = '';
    if (openSvc.isNotEmpty &&
        !items.any((i) => i.title == openSvc) &&
        !svc.containsKey(svcKey(openSvc)))
      openSvc = '';
    if (filter.startsWith('s:')) filter = '';
    await tick();
  }

  Future<void> tick() async {
    if (locked) return;
    final c = await _c.invokeMethod('codes') as List;
    codes = {
      for (final e in c)
        e['id'] as String: CodeInfo(e['code'], e['left'], e['period']),
    };
    notifyListeners();
  }

  Future<Map<String, dynamic>> _call(
    String m, [
    Map<String, dynamic>? a,
  ]) async {
    final r = Map<String, dynamic>.from(
      await _c.invokeMethod(m, {'title': l.t('unlock_prompt'), ...?a}),
    );
    if (r['ok'] == true) await refresh();
    return r;
  }

  String errText(Object? e) {
    switch (e) {
      case 'invalid':
        return l.t('invalid');
      case 'dup':
        return l.t('dup');
      case 'bad':
        return l.t('import_fail');
      default:
        return l.t('err_save');
    }
  }

  Future<String?> addLink(String uri) async {
    final r = await _call('add', {'uri': uri});
    return r['ok'] == true ? null : errText(r['err']);
  }

  Future<String?> addManual(Map<String, dynamic> f) async {
    final r = await _call('add', f);
    return r['ok'] == true ? null : errText(r['err']);
  }

  Future<String?> deleteMany(List<String> ids, {String? appPw}) async {
    final r = await _call('delete', {'ids': ids, 'appPw': appPw});
    if (r['ok'] == true) {
      selected.removeAll(ids);
      notifyListeners();
      return null;
    }
    return reauthErr(r['err']);
  }

  String reauthErr(Object? e) => e == 'badpw' ? l.t('pw_bad') : errText(e);

  Future<String?> setTags(
    List<String> ids,
    List<String> tags,
    String mode,
  ) async {
    final r = await _call('setTags', {'ids': ids, 'tags': tags, 'mode': mode});
    return r['ok'] == true ? null : errText(r['err']);
  }

  Future<void> saveCustomTags(List<String> t) => setPref('tags', t.join('\n'));

  Future<Map<String, dynamic>> scan() async => Map<String, dynamic>.from(
    await _c.invokeMethod('scan', {
      'hint': l.t('scan_hint'),
      'close': l.t('cancel'),
    }),
  );

  Future<Map<String, dynamic>> interopExport(
    List<String> ids, {
    String? appPw,
  }) async => Map<String, dynamic>.from(
    await _c.invokeMethod('interopExport', {
      'ids': ids,
      'appPw': appPw,
      'title': l.t('export_prompt'),
    }),
  );

  Future<String?> setLock(String mode, {String? newPw, String? appPw}) async {
    final r = Map<String, dynamic>.from(
      await _c.invokeMethod('setLock', {
        'mode': mode,
        'newPw': newPw,
        'appPw': appPw,
        'title': l.t('export_prompt'),
      }),
    );
    if (r['ok'] == true) {
      lockMode = mode;
      notifyListeners();
      return null;
    }
    return r['err'] == 'pw_short'
        ? l.t('pw_len')
        : r['err'] == 'badpw'
        ? l.t('pw_bad')
        : r['err'] == 'nolock'
        ? l.t('nolock_body')
        : errText(r['err']);
  }

  Future<String?> changePw(String old, String next) async {
    final r = Map<String, dynamic>.from(
      await _c.invokeMethod('changePw', {
        'newPw': next,
        'appPw': old,
        'title': l.t('export_prompt'),
      }),
    );
    return r['ok'] == true
        ? null
        : r['err'] == 'pw_short'
        ? l.t('pw_len')
        : r['err'] == 'badpw'
        ? l.t('pw_bad')
        : errText(r['err']);
  }

  Future<void> hotpNext(String id) async => _call('hotpNext', {'id': id});

  Future<Map<String, dynamic>> reveal(String id, {String? appPw}) async {
    return Map<String, dynamic>.from(
      await _c.invokeMethod('reveal', {
        'id': id,
        'appPw': appPw,
        'title': l.t('reveal_prompt'),
      }),
    );
  }

  Future<String?> export(
    String pw, {
    List<String> ids = const [],
    String? appPw,
  }) async {
    final r = Map<String, dynamic>.from(
      await _c.invokeMethod('export', {
        'pw': pw,
        'ids': ids,
        'appPw': appPw,
        'title': l.t('export_prompt'),
      }),
    );
    return r['ok'] == true ? null : reauthErr(r['err']);
  }

  Future<void> pickImport() => _c.invokeMethod('pickImport');

  Future<void> cancelImport() async {
    importReady = false;
    await _c.invokeMethod('cancelImport');
    notifyListeners();
  }

  Future<String?> importGo(String pw) async {
    final r = await _call('importGo', {'pw': pw});
    if (r['ok'] == true) {
      importReady = false;
      say('${l.t('import_done')}: ${r['added']}');
      return null;
    }
    return errText(r['err']);
  }

  Future<String?> migrate(String link) async {
    final r = await _call('migrate', {'link': link});
    if (r['ok'] == true) {
      final s = (r['skipped'] as int?) ?? 0;
      say(
        '${l.t('import_done')}: ${r['added']}${s > 0 ? '  ·  ${l.t('migrate_skipped')}: $s' : ''}',
      );
      return null;
    }
    return errText(r['err']);
  }

  Future<void> resetVault() async {
    await _c.invokeMethod('resetVault');
    vaultError = false;
    confirmReset = false;
    await refresh();
  }

  Future<void> copy(String text) async {
    await _c.invokeMethod('copy', {'text': text});
    say(l.t('copied'));
  }

  Future<void> lock() async {
    await _c.invokeMethod('lock');
    _lockLocal();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
