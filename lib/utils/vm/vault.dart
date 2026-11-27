part of '../Vm.utils.dart';

/// Account editing and the vault operations behind it: tags, edits, lock mode,
/// password changes, HOTP, reveal, and the two backup exports.
///
/// Callers must import Vm.utils.dart directly: extension members are only in
/// scope where the declaring library is imported, not through an indirect import.
extension VmVault on Vm {
  Future<String?> setTags(
    List<String> ids,
    List<String> tags,
    String mode,
  ) async {
    final r = await _call('setTags', {'ids': ids, 'tags': tags, 'mode': mode});
    return r['ok'] == true ? null : errText(r['err']);
  }

  Future<String?> updateAccount(
    String id,
    String issuer,
    String name, {
    String? note,
  }) async {
    final r = await _call('update', {
      'id': id,
      'issuer': issuer,
      'name': name,
      'note': ?note,
    });
    return r['ok'] == true ? null : errText(r['err']);
  }

  Future<void> saveCustomTags(List<String> t) => setPref('tags', t.join('\n'));

  Future<Map<String, dynamic>> scan() async => await Vm._c.map('scan', {
    'hint': l.t('scan_hint'),
    'close': l.t('cancel'),
  });

  Future<Map<String, dynamic>> interopExport(
    List<String> ids, {
    String? appPw,
  }) async => await Vm._c.map('interopExport', {
    'ids': ids,
    'appPw': appPw,
    'title': l.t('export_prompt'),
  });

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
    final r = await Vm._c.map('setLock', {
      'mode': mode,
      'newPw': newPw,
      'appPw': appPw,
      'title': l.t('export_prompt'),
    });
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
    final r = await Vm._c.map('changePw', {
      'newPw': next,
      'appPw': old,
      'title': l.t('export_prompt'),
    });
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
    return await Vm._c.map('reveal', {
      'id': id,
      'appPw': appPw,
      'title': l.t('reveal_prompt'),
    });
  }

  Future<String?> export(
    String pw, {
    List<String> ids = const [],
    String? appPw,
  }) async {
    _encExport = ids.isEmpty || ids.length >= items.length;
    final r = await Vm._c.map('export', {
      'pw': pw,
      'ids': ids,
      'appPw': appPw,
      'title': l.t('export_prompt'),
    });
    return r['ok'] == true ? null : reauthErr(r['err']);
  }

  Future<String?> plainExport(
    String format, {
    List<String> ids = const [],
    String? appPw,
  }) async {
    _encExport = false;
    final r = await Vm._c.map('plainExport', {
      'format': format,
      'ids': ids,
      'appPw': appPw,
      'title': l.t('export_prompt'),
    });
    if (r['ok'] != true) return reauthErr(r['err']);
    final n = (r['skipped'] as num?)?.toInt() ?? 0;
    if (n > 0) say(l.t('exp_skipped').replaceAll('{n}', '$n'));
    return null;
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
    final r = await Vm._c.map('eraseAll', {
      'title': l.t('export_prompt'),
      'appPw': appPw,
    });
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
    final r = await Vm._c.invokeMethod('resetVault');
    if (r is Map && r['mode'] is String) lockMode = r['mode'] as String;
    vaultError = false;
    confirmReset = false;
    await refresh();
  }
}
