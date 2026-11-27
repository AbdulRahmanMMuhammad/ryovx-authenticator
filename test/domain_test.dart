import 'package:flutter_test/flutter_test.dart';
import 'package:ryovx_auth/utils/Vm.utils.dart';

void main() {
  test('a pasted URL keeps only the host', () {
    expect(Vm.normalizeDomain('https://example.com/login?x=1'), 'example.com');
    expect(Vm.normalizeDomain('http://example.com'), 'example.com');
    expect(Vm.normalizeDomain('  EXAMPLE.com.  '), 'example.com');
  });

  test('hosts that cannot be fetched are refused', () {
    expect(Vm.normalizeDomain('localhost'), isNull);
    expect(Vm.normalizeDomain('192.168.1.1'), isNull);
    expect(Vm.normalizeDomain('box.local'), isNull);
    expect(Vm.normalizeDomain('example'), isNull);
    expect(Vm.normalizeDomain('exa mple.com'), isNull);
  });
}
