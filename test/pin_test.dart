import 'package:flutter_test/flutter_test.dart';
import 'package:ryovx_auth/utils/Vm.utils.dart';

void main() {
  testWidgets('favorites are listed first and keep relative order', (t) async {
    final vm = Vm();
    vm.items = [
      const Item('1', 'Alpha', 'a', 'totp'),
      const Item('2', 'Beta', 'b', 'totp', [Vm.pinTag]),
      const Item('3', 'Gamma', 'c', 'totp'),
      const Item('4', 'Delta', 'd', 'totp', [Vm.pinTag, 'Work']),
    ];
    expect(vm.visible.map((e) => e.id).toList(), ['2', '4', '1', '3']);
    expect(vm.isPinned(vm.items[0]), false);
    expect(vm.isPinned(vm.items[1]), true);
  });

  testWidgets('A-Z sort keeps favorites first', (t) async {
    final vm = Vm();
    vm.items = [
      const Item('1', 'Zed', 'a', 'totp'),
      const Item('2', 'Beta', 'b', 'totp'),
      const Item('3', 'Yak', 'c', 'totp', [Vm.pinTag]),
      const Item('4', 'Alpha', 'd', 'totp'),
    ];
    vm.sort = 'az';
    expect(vm.visible.map((e) => e.id).toList(), ['3', '4', '2', '1']);
  });
}
