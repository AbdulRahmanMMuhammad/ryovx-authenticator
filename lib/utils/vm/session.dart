part of '../Vm.utils.dart';

/// The lock and unlock lifecycle: what happens when a session opens, closes or
/// is retried, and the device-credential prompts behind it.
///
/// Callers must import Vm.utils.dart directly: extension members are only in
/// scope where the declaring library is imported, not through an indirect import.
extension VmSession on Vm {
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
    if (await Vm._c.invokeMethod('chooseNone') == true) {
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

  Future<String?> unlockPw(String pw) async {
    if (prompting) return null;
    prompting = true;
    final r = await Vm._c.map('unlock', {'pw': pw});
    prompting = false;
    waitSeconds = (r['wait'] as num?)?.toInt() ?? 0;
    if (r['ok'] == true) {
      vaultError = r['vaultError'] == true;
      locked = false;
      sessionStarted = true;
      await refresh();
      _startTicker();
      _afterSession();
      notifyListeners();
      return null;
    }
    notifyListeners();
    return r['err'] == 'wait'
        ? '${l.t('pw_wait')} ${l.n('seconds_n', waitSeconds)}'
        : l.t('pw_bad');
  }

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
    final st = await Vm._c.map('status');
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
    final r = await Vm._c.map('unlock', {'title': l.t('unlock_prompt')});
    prompting = false;
    if (r['ok'] == true) {
      bootFailed = false;
      vaultError = r['vaultError'] == true;
      locked = false;
      sessionStarted = true;
      await refresh();
      _startTicker();
      _afterSession();
    } else {
      if (noLock) bootFailed = true;
      if (!noLock && r['err'] != null && r['err'] != 'nolock') {
        message = r['err'] as String;
      }
    }
    notifyListeners();
  }

  Future<void> copy(String text) async {
    if (tourDemo) return;
    if (haptic != 'off') {
      Vm._c.invokeMethod('vibrate');
    }
    await Vm._c.invokeMethod('copy', {'text': text});
    say(l.t('copied'));
  }

  Future<void> lock() async {
    await Vm._c.invokeMethod('lock');
    _lockLocal();
  }
}
