import 'package:flutter_test/flutter_test.dart';
import 'package:ryovx_auth/utils/Plain.utils.dart';

void main() {
  test('a base32 secret imports unchanged', () {
    final r = parsePlain(
      '[{"type":"totp","label":"a@b.c","secret":"JBSWY3DPEHPK3PXP"}]',
    )!;
    expect(r.skipped, 0);
    expect(r.uris.single, contains('secret=JBSWY3DPEHPK3PXP'));
  });

  test('a base64 secret is converted to base32', () {
    // RFC 4648: "foobar" is Zm9vYmFy in base64 and MZXW6YTBOI in base32.
    final r = parsePlain(
      '{"db":{"entries":[{"type":"totp","name":"a","info":{"secret":"Zm9vYmFy"}}]}}',
    )!;
    expect(r.skipped, 0);
    expect(r.uris.single, contains('secret=MZXW6YTBOI'));
  });

  test('an empty secret is skipped, not imported', () {
    final r = parsePlain('[{"type":"totp","label":"a","secret":""}]')!;
    expect(r.uris, isEmpty);
    expect(r.skipped, 1);
  });
}
