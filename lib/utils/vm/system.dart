part of '../Vm.utils.dart';

/// Display preferences, backup reminders and the accessibility/autofill
/// bridge. The fields these read stay on Vm; only the behaviour lives here.
extension VmSystem on Vm {
  bool codeHidden(String id) {
    if (hide != 'on' || tourDemo) return false;
    final u = _reveal[id];
    return u == null || u < DateTime.now().millisecondsSinceEpoch;
  }

  void revealCode(String id) {
    _reveal[id] = DateTime.now().millisecondsSinceEpoch + 10000;
    acc.bump();
    say(l.t('revealed'));
  }

  Future<void> _markBackup() async {
    final t = DateTime.now().millisecondsSinceEpoch;
    backupAt = t;
    await Vm._c.invokeMethod('setPref', {'key': 'backup', 'value': '$t'});
    notifyListeners();
  }

  bool get backupDue {
    if (tourDemo || items.isEmpty || locked || vaultError) return false;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now < backupSnooze) return false;
    return backupAt == 0 || now - backupAt > Vm.backupDays * 86400000;
  }

  Future<void> snoozeBackup() async {
    final t = DateTime.now().millisecondsSinceEpoch + 7 * 86400000;
    backupSnooze = t;
    await Vm._c.invokeMethod('setPref', {'key': 'bsnooze', 'value': '$t'});
    notifyListeners();
  }

  Future<void> refreshAutofill() async {
    try {
      final r = await Vm._c.map('a11yState');
      final s = r['supported'] == true, o = r['enabled'] == true;
      if (s == autofillSupported && o == autofillOn) return;
      autofillSupported = s;
      autofillOn = o;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> openAutofillSetup() async {
    try {
      await Vm._c.map('a11ySetup');
    } catch (_) {}
  }

  void buzz() => Vm._c.invokeMethod('vibrate');

  Future<void> turnOffA11y() async {
    try {
      await Vm._c.map('a11yOff');
    } catch (_) {}
    autofillOn = false;
    notifyListeners();
    await refreshAutofill();
  }

  Future<void> pickImport() => Vm._c.invokeMethod('pickImport');

  Future<void> cancelImport() async {
    importReady = false;
    await Vm._c.invokeMethod('cancelImport');
    notifyListeners();
  }
}
