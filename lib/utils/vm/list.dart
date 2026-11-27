part of '../Vm.utils.dart';

/// What the list shows: tags, the visible subset, pinning and manual order.
///
/// Callers must import Vm.utils.dart directly: extension members are only in
/// scope where the declaring library is imported, not through an indirect import.
extension VmList on Vm {
  String tagLabel(String t) => Vm.defaultTags.contains(t) ? l.t('tag_$t') : t;
  List<String> get allTags => [
    ...Vm.defaultTags,
    ...customTags.where((t) => !Vm.defaultTags.contains(t)),
    ...{for (final i in items) ...i.tags}
        .where((t) => !Vm.defaultTags.contains(t) && !customTags.contains(t)),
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

  void toggleSort() {
    sort = sort == 'az' ? 'added' : 'az';
    setPref('sort', sort);
  }

  bool isPinned(Item i) => i.tags.contains(Vm.pinTag);

  Future<String?> togglePin(Item i) => setTags(
    [i.id],
    isPinned(i)
        ? i.tags.where((x) => x != Vm.pinTag).toList()
        : [...i.tags, Vm.pinTag],
    'set',
  );

  List<Item> get visible {
    final l = [
      for (final i in items)
        if (_matches(i) && (openSvc.isEmpty || i.title == openSvc)) i,
    ];
    if (sort == 'az') {
      l.sort(
        (a, b) => a.display.toLowerCase().compareTo(b.display.toLowerCase()),
      );
    }
    if (sort != 'az' && order.isNotEmpty) {
      final pos = {for (var k = 0; k < order.length; k++) order[k]: k};
      final end = order.length;
      final idx = {for (var k = 0; k < l.length; k++) l[k].id: k};
      l.sort((a, b) {
        final c = (pos[a.id] ?? end).compareTo(pos[b.id] ?? end);
        return c != 0 ? c : idx[a.id]!.compareTo(idx[b.id]!);
      });
    }
    return [...l.where(isPinned), ...l.where((i) => !isPinned(i))];
  }

  List<Item> get reorderBase {
    final saved = order;
    final l = [...items];
    if (saved.isNotEmpty) {
      final pos = {for (var k = 0; k < saved.length; k++) saved[k]: k};
      final idx = {for (var k = 0; k < l.length; k++) l[k].id: k};
      l.sort((a, b) {
        final c = (pos[a.id] ?? saved.length).compareTo(
          pos[b.id] ?? saved.length,
        );
        return c != 0 ? c : idx[a.id]!.compareTo(idx[b.id]!);
      });
    }
    return [...l.where(isPinned), ...l.where((i) => !isPinned(i))];
  }

  Future<void> saveOrder(List<String> ids) => setPref('order', ids.join(','));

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
    list.toggle(id);
    notifyListeners();
  }

  void selectAll() {
    list.select(visible.map((e) => e.id));
    notifyListeners();
  }

  void clearSel() {
    list.clear();
    notifyListeners();
  }
}
