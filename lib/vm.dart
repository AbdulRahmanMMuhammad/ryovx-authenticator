import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'l10n.dart';

class Item {
  final String id, issuer, name, type;
  const Item(this.id, this.issuer, this.name, this.type);
  String get title => issuer.isEmpty ? name : issuer;
  String get subtitle => issuer.isEmpty ? '' : name;
}

class CodeInfo {
  final String code;
  final int left, period;
  const CodeInfo(this.code, this.left, this.period);
}

class Vm extends ChangeNotifier {
  static const _c = MethodChannel('ryovx/core');
  final navKey = GlobalKey<NavigatorState>();
  bool locked = true, secure = true, vaultError = false, prompting = false, confirmReset = false, importReady = false;
  String theme = 'system', lang = 'system';
  List<Item> items = [];
  Map<String, CodeInfo> codes = {};
  String? message;
  Timer? _timer;

  Vm() {
    _c.setMethodCallHandler(_onCall);
  }

  String get code => L.resolve(lang, PlatformDispatcher.instance.locale.languageCode);
  L get l => L(code);
  ThemeMode get themeMode => theme == 'light' ? ThemeMode.light : theme == 'dark' ? ThemeMode.dark : ThemeMode.system;
  Locale? get locale => L.supported.contains(lang) ? Locale(lang) : null;

  Future<dynamic> _onCall(MethodCall m) async {
    switch (m.method) {
      case 'locked':
        _lockLocal();
      case 'exported':
        say(l.t(m.arguments == true ? 'export_done' : 'export_fail'));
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
    importReady = await _c.invokeMethod('hasImport') == true;
    await unlock();
  }

  Future<void> setPref(String key, String value) async {
    if (key == 'theme') theme = value;
    if (key == 'lang') lang = value;
    await _c.invokeMethod('setPref', {'key': key, 'value': value});
    notifyListeners();
  }

  Future<void> unlock() async {
    if (prompting) return;
    final st = Map<String, dynamic>.from(await _c.invokeMethod('status'));
    secure = st['secure'] == true;
    if (!secure) {
      locked = true;
      notifyListeners();
      return;
    }
    prompting = true;
    final r = Map<String, dynamic>.from(await _c.invokeMethod('unlock', {'title': l.t('unlock_prompt')}));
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
    items = [for (final e in l1) Item(e['id'], e['issuer'], e['name'], e['type'])];
    await tick();
  }

  Future<void> tick() async {
    if (locked) return;
    final c = await _c.invokeMethod('codes') as List;
    codes = {for (final e in c) e['id'] as String: CodeInfo(e['code'], e['left'], e['period'])};
    notifyListeners();
  }

  Future<Map<String, dynamic>> _call(String m, [Map<String, dynamic>? a]) async {
    final r = Map<String, dynamic>.from(await _c.invokeMethod(m, {'title': l.t('unlock_prompt'), ...?a}));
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

  Future<void> delete(String id) async => _call('delete', {'id': id});

  Future<void> hotpNext(String id) async => _call('hotpNext', {'id': id});

  Future<Map<String, dynamic>> reveal(String id) async {
    return Map<String, dynamic>.from(await _c.invokeMethod('reveal', {'id': id, 'title': l.t('reveal_prompt')}));
  }

  Future<String?> export(String pw) async {
    final r = Map<String, dynamic>.from(await _c.invokeMethod('export', {'pw': pw, 'title': l.t('export_prompt')}));
    return r['ok'] == true ? null : errText(r['err']);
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
      say('${l.t('import_done')}: ${r['added']}${s > 0 ? '  ·  ${l.t('migrate_skipped')}: $s' : ''}');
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
