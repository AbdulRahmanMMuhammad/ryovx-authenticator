import 'dart:async';
import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../localization/l10n.dart';
import 'Tour.utils.dart';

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

class RouteTrack extends NavigatorObserver {
  final routes = <Route<dynamic>>[];
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previous) =>
      routes.add(route);
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previous) =>
      routes.remove(route);
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previous) =>
      routes.remove(route);
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    routes.remove(oldRoute);
    if (newRoute != null) routes.add(newRoute);
  }
}

class Vm extends ChangeNotifier {
  final tracker = RouteTrack();
  bool sessionStarted = false;
  Route<dynamic>? lockRoute;
  static const sensitiveRoutes = {
    'AddPage',
    'ExportPage',
    'PwPage',
    'QrExportPage',
    'ImportPage',
    'MigratePage',
  };
  static final _c = _Core();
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
      anim = 'on',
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
  bool get lockUi => !secure || (!noLock && locked) || (noLock && bootFailed);
  bool statusKnown = false, tourOnboard = false, tourAfterTransfer = false;

  void _afterSession() {
    if (!tourOnboard) return;
    tourOnboard = false;
    if (openTransfer) {
      tourAfterTransfer = true;
    } else {
      requestTour();
    }
  }

  void transferClosed() {
    if (!tourAfterTransfer) return;
    tourAfterTransfer = false;
    if (sessionStarted && !locked) requestTour();
  }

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

  bool tourPending = false;
  void requestTour() {
    tourPending = true;
    notifyListeners();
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
              'w': (v['w'] as String?) ?? '',
              't': (v['t'] as String?) ?? '',
            };
          }
        }
      }
    } catch (_) {}
    svc = out;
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

  static String? normalizeDomain(String raw) {
    var d = raw.trim().toLowerCase();
    if (d.startsWith('https://')) d = d.substring(8);
    final cut = d.indexOf('/');
    if (cut >= 0) d = d.substring(0, cut);
    if (d.endsWith('.')) d = d.substring(0, d.length - 1);
    if (d.isEmpty || d.length > 253) return null;
    if (d == 'localhost' ||
        d.endsWith('.local') ||
        d.endsWith('.localhost') ||
        d.endsWith('.internal') ||
        d.endsWith('.lan') ||
        d.endsWith('.home.arpa')) {
      return null;
    }
    final labels = d.split('.');
    if (labels.length < 2) return null;
    final ok = RegExp(r'^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$');
    for (final x in labels) {
      if (!ok.hasMatch(x)) return null;
    }
    if (RegExp(r'^[0-9]+$').hasMatch(labels.last)) return null;
    return d;
  }

  String domainOf(String service) => svc[svcKey(service)]?['w'] ?? '';

  Future<bool> _persistSvc(Map<String, Map<String, String>> m) async {
    final r = await _c.invokeMethod('setServices', {'svc': jsonEncode(m)});
    if (r is Map && r['ok'] == true) {
      svc = m;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<String?> saveDomain(String service, String domain) async {
    final d = domain.trim().isEmpty ? '' : normalizeDomain(domain);
    if (d == null) return 'bad';
    final key = svcKey(service);
    final cur = svc[key];
    final m = Map<String, Map<String, String>>.from(svc);
    final changed = (cur?['w'] ?? '') != d;
    if (d.isEmpty && cur == null) return null;
    m[key] = {
      'n': cur?['n'] ?? prettyService(service),
      'd': cur?['d'] ?? '',
      'l': changed ? '' : (cur?['l'] ?? ''),
      'w': d,
      't': changed ? '' : (cur?['t'] ?? ''),
    };
    return await _persistSvc(m) ? null : 'save';
  }

  Future<String?> fetchIcon(String service) async {
    final key = svcKey(service);
    final cur = svc[key];
    final d = cur?['w'] ?? '';
    if (cur == null || d.isEmpty) return 'bad';
    final Object? r;
    try {
      r = await _c.invokeMethod('fetchIcon', {'domain': d});
    } catch (_) {
      return 'fetch';
    }
    if (r is Map &&
        r['ok'] == true &&
        (r['png'] as String?)?.isNotEmpty == true) {
      final m = Map<String, Map<String, String>>.from(svc);
      m[key] = {
        ...cur,
        'l': r['png'] as String,
        't': DateTime.now().millisecondsSinceEpoch.toString(),
      };
      return await _persistSvc(m) ? null : 'save';
    }
    return (r is Map ? r['err'] as String? : null) ?? 'fetch';
  }

  static const iconMaxAge = Duration(days: 7);
  static const iconPerSession = 3;
  bool _iconsChecked = false;

  Future<void> refreshIcons() async {
    if (_iconsChecked || tourDemo || locked) return;
    _iconsChecked = true;
    final now = DateTime.now().millisecondsSinceEpoch;
    final due = [
      for (final e in svc.entries)
        if ((e.value['w'] ?? '').isNotEmpty &&
            (e.value['l'] ?? '').isNotEmpty &&
            now - (int.tryParse(e.value['t'] ?? '') ?? 0) >
                iconMaxAge.inMilliseconds)
          e.value['n']!,
    ].take(iconPerSession);
    for (final n in due) {
      if (locked || tourDemo) return;
      await fetchIcon(n);
    }
  }

  Future<void> clearService(String service) async {
    final m = Map<String, Map<String, String>>.from(svc)
      ..remove(svcKey(service));
    await _persistSvc(m);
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
    if (noLock) {
      _timer?.cancel();
      if (_opening) {
        _again = true;
      } else if (onboarded == 'yes' &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        unlock();
      }
      return;
    }
    _iconsChecked = false;
    if (tourDemo) view = _realView;
    Tour.reset();
    tourAfterTransfer = false;
    tourPending = false;
    tourDemo = false;
    _realItems = const [];
    items = [];
    codes = {};
    selected.clear();
    confirmReset = false;
    _timer?.cancel();
    for (final r in List.of(tracker.routes)) {
      if (sensitiveRoutes.contains(r.settings.name) || r is! PageRoute) {
        navKey.currentState?.removeRoute(r);
      }
    }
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
    anim = (p['anim'] as String?) ?? 'on';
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
    if (key == 'anim') anim = value;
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
      sessionStarted = true;
      await refresh();
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
      _afterSession();
      notifyListeners();
      return null;
    }
    notifyListeners();
    return r['err'] == 'wait'
        ? '${l.t('pw_wait')} ${l.n('seconds_n', waitSeconds)}'
        : l.t('pw_bad');
  }

  bool _opening = false, _again = false, bootFailed = false;

  Future<void> unlock() async {
    if (_opening) {
      _again = true;
      return;
    }
    _opening = true;
    try {
      var n = 0;
      do {
        _again = false;
        await _unlockOnce();
      } while (_again && ++n < 3);
      if (_again) {
        _again = false;
        if (noLock) {
          bootFailed = true;
          notifyListeners();
        }
      }
    } finally {
      _opening = false;
    }
  }

  Future<void> retryBoot() async {
    bootFailed = false;
    notifyListeners();
    await unlock();
  }

  Future<void> _unlockOnce() async {
    if (prompting) return;
    try {
      await _unlockBody();
    } catch (_) {
      prompting = false;
      statusKnown = true;
      if (noLock) bootFailed = true;
      notifyListeners();
    }
  }

  Future<void> _unlockBody() async {
    final st = Map<String, dynamic>.from(await _c.invokeMethod('status'));
    secure = st['secure'] == true;
    lockMode = (st['mode'] as String?) ?? lockMode;
    waitSeconds = (st['wait'] as num?)?.toInt() ?? 0;
    statusKnown = true;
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
      bootFailed = false;
      vaultError = r['vaultError'] == true;
      locked = false;
      sessionStarted = true;
      await refresh();
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
      _afterSession();
    } else {
      if (noLock) bootFailed = true;
      if (!noLock && r['err'] != null && r['err'] != 'nolock') {
        message = r['err'] as String;
      }
    }
    notifyListeners();
  }

  Future<void> refresh() async {
    if (tourDemo) return;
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
    notifyListeners();
    refreshIcons();
  }

  final tickN = ValueNotifier<int>(0);

  Future<void> tick() async {
    if (locked) return;
    if (tourDemo) {
      codes = demoCodes();
      tickN.value++;
      return;
    }
    final c = await _c.invokeMethod('codes') as List;
    codes = {
      for (final e in c)
        e['id'] as String: CodeInfo(e['code'], e['left'], e['period']),
    };
    tickN.value++;
  }

  bool get tourDemo => _Core.demo;
  set tourDemo(bool v) => _Core.demo = v;
  List<Item> _realItems = const [];
  String _realView = 'list';
  static const demoItems = [
    Item('demo1', 'GitHub', 'demo@example.com', 'totp', ['work']),
    Item('demo2', 'Google', 'demo@example.com', 'totp', ['personal']),
    Item('demo3', 'Discord', 'demo_user', 'totp', ['social']),
    Item('demo4', 'Dropbox', 'demo@example.com', 'totp', ['work']),
    Item('demo5', 'Notion', 'demo@example.com', 'totp', ['personal']),
  ];

  Map<String, CodeInfo> demoCodes() {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final step = now ~/ 30;
    return {
      for (final i in demoItems)
        i.id: CodeInfo(
          (((i.id.hashCode & 0xffff) * 7919 + step * 104729) % 900000 + 100000)
              .toString(),
          30 - now % 30,
          30,
        ),
    };
  }

  void enterTourDemo() {
    if (tourDemo) return;
    tourDemo = true;
    _realItems = items;
    _realView = view;
    items = List.of(demoItems);
    selected.clear();
    filter = '';
    query = '';
    view = 'list';
    openSvc = '';
    codes = demoCodes();
    notifyListeners();
  }

  Future<void> leaveTourDemo() async {
    if (!tourDemo) return;
    tourDemo = false;
    items = _realItems;
    _realItems = const [];
    view = _realView;
    codes = {};
    selected.clear();
    navKey.currentState?.popUntil((r) => r.isFirst);
    if (!locked) {
      await refresh();
    } else {
      notifyListeners();
    }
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
        final c = e is String && e.contains(':') ? e.split(':').last : null;
        return c == null ? l.t('err_save') : '${l.t('err_save')} ($c)';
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

  Future<String?> updateAccount(String id, String issuer, String name) async {
    final r = await _call('update', {'id': id, 'issuer': issuer, 'name': name});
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

  bool lockBusy = false;

  Future<String?> setLock(String mode, {String? newPw, String? appPw}) async {
    if (lockBusy) return '';
    lockBusy = true;
    try {
      return await _setLock(mode, newPw: newPw, appPw: appPw);
    } finally {
      lockBusy = false;
    }
  }

  Future<String?> _setLock(String mode, {String? newPw, String? appPw}) async {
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
        : r['err'] == 'canceled'
        ? ''
        : errText(r['err']);
  }

  Future<String?> changePw(String old, String next) async {
    if (lockBusy) return '';
    lockBusy = true;
    try {
      return await _changePw(old, next);
    } finally {
      lockBusy = false;
    }
  }

  Future<String?> _changePw(String old, String next) async {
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

  Future<String?> eraseAll({String? appPw}) async {
    final r = Map<String, dynamic>.from(
      await _c.invokeMethod('eraseAll', {
        'title': l.t('export_prompt'),
        'appPw': appPw,
      }),
    );
    if (r['ok'] != true) return reauthErr(r['err']);
    lockMode = (r['mode'] as String?) ?? 'device';
    vaultError = false;
    items = [];
    codes = {};
    await refresh();
    notifyListeners();
    return null;
  }

  Future<void> resetVault() async {
    final r = await _c.invokeMethod('resetVault');
    if (r is Map && r['mode'] is String) lockMode = r['mode'] as String;
    vaultError = false;
    confirmReset = false;
    await refresh();
  }

  Future<void> copy(String text) async {
    if (tourDemo) return;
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

class _Core {
  static const _ch = MethodChannel('ryovx/core');
  static bool demo = false;
  static const _safe = {
    'getPrefs',
    'status',
    'lock',
    'hasImport',
    'cancelImport',
  };

  void setMethodCallHandler(Future<dynamic> Function(MethodCall) h) =>
      _ch.setMethodCallHandler(h);

  Future<dynamic> invokeMethod(String m, [dynamic a]) {
    if (demo && !_safe.contains(m)) {
      return Future.value(<String, dynamic>{'ok': false, 'err': 'demo'});
    }
    return _ch.invokeMethod(m, a);
  }
}
