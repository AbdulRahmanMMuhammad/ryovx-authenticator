part of '../Vm.utils.dart';

/// The one-second code refresh and the guided tour's demo data.
///
/// Callers must import Vm.utils.dart directly: extension members are only in
/// scope where the declaring library is imported, not through an indirect import.
extension VmCodes on Vm {
  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  Future<void> tick() async {
    if (locked) return;
    if (tourDemo) {
      codes = demoCodes();
      return;
    }
    if (_ticking) return;
    _ticking = true;
    try {
      final c = await Vm._c.invokeMethod('codes') as List;
      if (locked) return;
      codes = {
        for (final e in c)
          e['id'] as String: CodeInfo(
            e['code'],
            e['left'],
            e['period'],
            (e['next'] as String?) ?? '',
          ),
      };
    } finally {
      _ticking = false;
    }
  }

  bool get tourDemo => Core.demo;
  set tourDemo(bool v) => Core.demo = v;

  Map<String, CodeInfo> demoCodes() {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final step = now ~/ 30;
    return {
      for (final i in Vm.demoItems)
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
    items = List.of(Vm.demoItems);
    list.clear();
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
    list.clear();
    navKey.currentState?.popUntil((r) => r.isFirst);
    if (!locked) {
      await refresh();
    } else {
      notifyListeners();
    }
  }
}
