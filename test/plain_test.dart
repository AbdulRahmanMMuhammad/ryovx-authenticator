import 'package:flutter_test/flutter_test.dart';
import 'package:ryovx_auth/utils/Plain.utils.dart';

void main() {
  test('aegis plain', () {
    final r = parsePlain(
      '{"db":{"entries":[{"type":"totp","name":"bob","issuer":"Acme","info":{"secret":"jbsw y3dp","algo":"SHA256","digits":8,"period":60}},{"type":"steam","name":"s","issuer":"Steam","info":{"secret":"AAAA"}}]}}',
    )!;
    expect(r.skipped, 0);
    expect(r.uris.first,
        'otpauth://totp/Acme%3Abob?secret=JBSWY3DP&issuer=Acme&algorithm=SHA256&digits=8&period=60');
    expect(r.uris.last.contains('ryovxtype=steam'), true);
    expect(r.uris.last.contains('digits=5'), true);
  });
  test('2fas plain', () {
    final r = parsePlain(
      '{"services":[{"name":"GitHub","secret":"JBSWY3DPEHPK3PXP","otp":{"account":"me","digits":6,"period":30,"algorithm":"SHA1","tokenType":"TOTP"}}]}',
    )!;
    expect(r.uris.single.startsWith('otpauth://totp/GitHub%3Ame?'), true);
    expect(r.uris.single.contains('secret=JBSWY3DPEHPK3PXP'), true);
  });
  test('andotp plain and hotp', () {
    final r = parsePlain(
      '[{"secret":"JBSWY3DPEHPK3PXP","issuer":"X","label":"a","digits":6,"type":"HOTP","algorithm":"SHA1","counter":5}]',
    )!;
    expect(r.uris.single.contains('counter=5'), true);
    expect(r.uris.single.startsWith('otpauth://hotp/'), true);
  });
  test('aegis spec sample', () {
    final r = parsePlain(
      '{"version":1,"header":{"slots":null,"params":null},"db":{"version":3,"entries":[{"type":"totp","uuid":"01234567-89ab-cdef-0123-456789abcdef","name":"Mason","issuer":"Deno","note":"","icon":null,"icon_mime":null,"icon_hash":null,"favorite":false,"info":{"secret":"4SJHB4GSD43FZBAI7C2HLRJGPQ","algo":"SHA1","digits":6,"period":30},"groups":[]}],"groups":[]}}',
    )!;
    expect(r.skipped, 0);
    expect(r.uris.single.contains('secret=4SJHB4GSD43FZBAI7C2HLRJGPQ'), true);
    expect(r.uris.single.startsWith('otpauth://totp/Deno%3AMason?'), true);
  });
  test('2fas full model and steam', () {
    final r = parsePlain(
      '{"services":[{"name":"Steam","secret":"JBSWY3DPEHPK3PXP","updatedAt":1,"serviceTypeID":null,"otp":{"link":null,"label":"Steam:me","account":"me","issuer":"Steam","digits":5,"period":30,"algorithm":"SHA1","counter":0,"tokenType":"STEAM","source":"Manual"},"order":{"position":0},"badge":null,"icon":null,"groupId":null}],"groups":[],"updatedAt":1,"schemaVersion":4,"appOrigin":"android"}',
    )!;
    expect(r.skipped, 0);
    expect(r.uris.single.contains('ryovxtype=steam'), true);
  });
  test('rejects other text', () {
    expect(parsePlain('hello'), isNull);
    expect(parsePlain('{"db":"encrypted"}'), isNull);
  });
}
