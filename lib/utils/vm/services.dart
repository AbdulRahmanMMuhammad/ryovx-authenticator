part of '../Vm.utils.dart';

/// Service metadata: the per-service domain and cached icon, kept in one
/// place so the account list, the service sheet and the icon refresh all
/// agree on the same store.
///
/// Callers must import Vm.utils.dart directly: extension members are only in
/// scope where the declaring library is imported, not through an indirect import.
extension VmServices on Vm {
  Future<void> loadServices() async {
    final r = await Vm._c.invokeMethod('getServices');
    if (r is! Map || r['ok'] != true) return;
    svc = await Work.run(decodeSvc, (r['svc'] as String?) ?? '');
    if (legacySvc.isNotEmpty) {
      final old = legacySvc;
      final cur = Map<String, Map<String, String>>.from(svc);
      final before = cur.length;
      final legacy = await Work.run(decodeSvc, old);
      for (final e in legacy.entries) {
        cur.putIfAbsent(e.key, () => e.value);
      }
      var ok = true;
      if (cur.length != before) {
        final w = await Vm._c.invokeMethod('setServices', {
          'svc': await Work.run(encodeSvc, cur),
        });
        ok = w is Map && w['ok'] == true;
      }
      if (ok) {
        await Vm._c.invokeMethod('setPref', {'key': 'svc', 'value': ''});
        legacySvc = '';
        final r2 = await Vm._c.invokeMethod('getServices');
        if (r2 is Map) {
          svc = await Work.run(decodeSvc, (r2['svc'] as String?) ?? '');
        }
      }
    }
  }

  String domainOf(String service) => svc[Vm.svcKey(service)]?['w'] ?? '';

  Future<bool> _persistSvc(Map<String, Map<String, String>> m) async {
    final r = await Vm._c.invokeMethod('setServices', {
      'svc': await Work.run(encodeSvc, m),
    });
    if (r is Map && r['ok'] == true) {
      svc = m;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<String?> saveDomain(String service, String domain) async {
    final d = domain.trim().isEmpty ? '' : Vm.normalizeDomain(domain);
    if (d == null) return 'bad';
    final key = Vm.svcKey(service);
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
    final key = Vm.svcKey(service);
    final cur = svc[key];
    final d = cur?['w'] ?? '';
    if (cur == null || d.isEmpty) return 'bad';
    final Object? r;
    try {
      r = await Vm._c.invokeMethod('fetchIcon', {'domain': d});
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

  Future<void> refreshIcons() async {
    if (_iconsChecked || tourDemo || locked) return;
    _iconsChecked = true;
    final now = DateTime.now().millisecondsSinceEpoch;
    final due = [
      for (final e in svc.entries)
        if ((e.value['w'] ?? '').isNotEmpty &&
            (e.value['l'] ?? '').isNotEmpty &&
            now - (int.tryParse(e.value['t'] ?? '') ?? 0) >
                Vm.iconMaxAge.inMilliseconds)
          e.value['n']!,
    ].take(Vm.iconPerSession);
    for (final n in due) {
      if (locked || tourDemo) return;
      await fetchIcon(n);
    }
  }

  Future<void> clearService(String service) async {
    final m = Map<String, Map<String, String>>.from(svc)
      ..remove(Vm.svcKey(service));
    await _persistSvc(m);
  }

  Map<String, List<Item>> get serviceGroups {
    final m = <String, List<Item>>{};
    for (final i in items) {
      if (_matches(i)) m.putIfAbsent(i.title, () => []).add(i);
    }
    if (query.trim().isEmpty && filter.isEmpty) {
      for (final s in svc.values) {
        final has = m.keys.any((k) => Vm.svcKey(k) == Vm.svcKey(s['n']!));
        if (!has) m[s['n']!] = [];
      }
    }
    final keys = m.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return {for (final k in keys) k: m[k]!};
  }
}
