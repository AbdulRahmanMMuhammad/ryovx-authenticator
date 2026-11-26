import 'package:flutter_test/flutter_test.dart';
import 'package:ryovx_auth/cubit/Browse.cubit.dart';
import 'package:ryovx_auth/cubit/Codes.cubit.dart';
import 'package:ryovx_auth/cubit/Session.cubit.dart';
import 'package:ryovx_auth/cubit/Tour.cubit.dart';
import 'package:ryovx_auth/cubit/Prefs.cubit.dart';
import 'package:ryovx_auth/cubit/Select.cubit.dart';
import 'package:ryovx_auth/utils/Vm.utils.dart';

void main() {
  test('browse cubit emits only on change and vm mirrors it', () async {
    final c = BrowseCubit();
    final seen = <BrowseState>[];
    final s = c.stream.listen(seen.add);
    c.setView('grid');
    c.setView('grid');
    c.setSort('az');
    await Future<void>.delayed(Duration.zero);
    await s.cancel();
    expect(seen.length, 2);
    expect(c.state.view, 'grid');
    expect(c.state.sort, 'az');
  });

  testWidgets('vm theme/lang/view/sort delegate to cubits', (
    t,
  ) async {
    final vm = Vm();
    vm.theme = 'dark';
    vm.lang = 'ar';
    vm.view = 'grid';
    vm.sort = 'az';
    await t.pump();
    expect(vm.prefs.state, const PrefsState(theme: 'dark', lang: 'ar'));
    expect(vm.browse.state, const BrowseState(view: 'grid', sort: 'az'));
    expect(vm.theme, 'dark');
    expect(vm.view, 'grid');
  });

  test('list cubit selection is immutable and filters work', () {
    final c = ListCubit();
    c.toggle('a');
    final first = c.state.selected;
    c.toggle('b');
    expect(first, {'a'});
    expect(c.state.selected, {'a', 'b'});
    c.deselect(['a']);
    expect(c.state.selected, {'b'});
    c.keep((id) => id == 'zzz');
    expect(c.state.selected, isEmpty);
    c.setQuery('x');
    c.setFilter('t:Work');
    c.setOpenSvc('Acme');
    expect(c.state.query, 'x');
    expect(c.state.filter, 't:Work');
    expect(c.state.openSvc, 'Acme');
  });

  test('codes cubit emits on every update and tour cubit clears', () async {
    final c = CodesCubit();
    final seen = <CodesState>[];
    final sub = c.stream.listen(seen.add);
    c.setItems(const [Item('a', 'A', 'u', 'totp', [])]);
    c.setCodes({'a': const CodeInfo('123456', 20, 30)});
    c.bump();
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(seen.length, 3);
    expect(c.state.items.single.id, 'a');
    expect(c.state.codes['a']!.code, '123456');
    final t = TourCubit()..setPending(true);
    expect(t.state.pending, true);
    t.clear();
    expect(t.state.pending, false);
  });

  test('session cubit starts locked and only emits on change', () async {
    final c = SessionCubit();
    expect(c.state.locked, true);
    expect(c.state.sessionStarted, false);
    final seen = <SessionState>[];
    final sub = c.stream.listen(seen.add);
    c.set(locked: true);
    c.set(locked: false);
    c.set(locked: false);
    c.set(locked: true, lockMode: 'none');
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(seen.length, 2);
    expect(c.state.lockMode, 'none');
    expect(c.state.locked, true);
  });
}
