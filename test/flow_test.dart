import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ryovx_auth/main.dart';

const ch = MethodChannel('ryovx/core');

class Fake {
  bool secure = true;
  bool unlockOk = true;
  String? unlockErr;
  bool vaultError = false;
  String addResult = 'ok';
  final calls = <String>[];
  final args = <String, Map>{};
  var accts = <Map<String, String>>[
    {'id': '1', 'issuer': 'Example', 'name': 'alice@example.com', 'type': 'totp'},
    {'id': '2', 'issuer': 'Acme Cloud', 'name': 'bob', 'type': 'hotp'},
    {'id': '3', 'issuer': 'Steam', 'name': 'carol', 'type': 'steam'},
  ];

  Future<dynamic> handle(MethodCall m) async {
    calls.add(m.method);
    args[m.method] = Map.from((m.arguments as Map?) ?? {});
    switch (m.method) {
      case 'status':
        return {'secure': secure, 'open': false, 'vaultError': vaultError};
      case 'unlock':
        if (!unlockOk) return {'ok': false, 'err': unlockErr};
        return {'ok': true, 'vaultError': vaultError};
      case 'list':
        return vaultError ? [] : accts;
      case 'codes':
        return [
          for (final a in accts)
            {'id': a['id'], 'code': a['type'] == 'steam' ? '7KQ4M' : a['type'] == 'hotp' ? '287082' : '492039', 'left': a['type'] == 'totp' ? 17 : a['type'] == 'steam' ? 17 : 0, 'period': a['type'] == 'hotp' ? 0 : 30}
        ];
      case 'add':
        return addResult == 'ok' ? {'ok': true} : {'ok': false, 'err': addResult};
      case 'delete':
        accts = accts.where((a) => a['id'] != m.arguments['id']).toList();
        return {'ok': true};
      case 'hotpNext':
      case 'migrate':
        return {'ok': true, 'added': 2, 'skipped': 1};
      case 'reveal':
        return {'ok': true, 'secret': 'JBSWY3DPEHPK3PXP', 'uri': 'x'};
      case 'export':
        return {'ok': true};
      case 'hasImport':
        return false;
      case 'importGo':
        return (m.arguments['pw'] == 'rightpassword') ? {'ok': true, 'added': 3} : {'ok': false, 'err': 'bad'};
      case 'getPrefs':
        return {'theme': prefs['theme'] ?? 'system', 'lang': prefs['lang'] ?? 'system'};
      case 'setPref':
        prefs[m.arguments['key']] = m.arguments['value'];
        return true;
      case 'resetVault':
        vaultError = false;
        return true;
      default:
        return true;
    }
  }

  final prefs = <String, String>{};
}

bool get renderShots => Platform.environment['RYOVX_SHOTS'] == '1';

Future<void> loadFonts() async {
  if (!renderShots) return;
  Future<ByteData> f(String p) async => ByteData.view((await File(p).readAsBytes()).buffer);
  final home = Platform.environment['HOME'];
  final base = '$home/sdk/flutter/bin/cache/artifacts/material_fonts';
  final r = FontLoader('Roboto')
    ..addFont(f('$base/Roboto-Regular.ttf'))
    ..addFont(f('$base/Roboto-Medium.ttf'))
    ..addFont(f('$base/Roboto-Bold.ttf'));
  await r.load();
  final ar = FontLoader('NotoSansArabic')..addFont(f('/usr/share/fonts/truetype/noto/NotoSansArabic-Regular.ttf'))..addFont(f('/usr/share/fonts/truetype/noto/NotoSansArabic-Bold.ttf'));
  await ar.load();
  final jp = FontLoader('NotoSansJP')..addFont(f('/usr/share/fonts/truetype/droid/DroidSansFallbackFull.ttf'));
  await jp.load();
  final dir = Directory('$home/.pub-cache/hosted/pub.dev').listSync().whereType<Directory>().firstWhere((d) => d.path.contains('cupertino_icons'));
  final ci = FontLoader('packages/cupertino_icons/CupertinoIcons')..addFont(f('${dir.path}/assets/CupertinoIcons.ttf'));
  await ci.load();
  final ic = FontLoader('MaterialIcons')..addFont(f('$base/MaterialIcons-Regular.otf'));
  await ic.load();
}

Future<Fake> boot(WidgetTester t, {void Function(Fake)? setup}) async {
  final fake = Fake();
  setup?.call(fake);
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(ch, fake.handle);
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  await t.pumpWidget(const RyovxApp());
  await t.pump();
  await settle(t, 900);
  return fake;
}

Future<void> settle(WidgetTester t, int ms) async {
  await t.pump();
  await t.pump(Duration(milliseconds: ms));
  await t.pump(Duration(milliseconds: ms));
}

Future<void> end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
}

Future<void> shot(WidgetTester t, String name) async {
  await settle(t, 900);
  if (!renderShots) return;
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('../shots/$name.png'));
}

Future<void> native(String method, dynamic arg) async {
  final data = const StandardMethodCodec().encodeMethodCall(MethodCall(method, arg));
  await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage('ryovx/core', data, (_) {});
}

void main() {
  setUpAll(loadFonts);

  testWidgets('unlock shows accounts and copy sends the code natively', (t) async {
    final f = await boot(t);
    expect(find.text('Example'), findsOneWidget);
    expect(find.text('492 039'), findsOneWidget);
    expect(find.text('287 082'), findsOneWidget);
    expect(find.text('7KQ4M'), findsOneWidget);
    await shot(t, 'home_en_light');
    await t.tap(find.text('492 039'));
    await t.pump();
    expect(f.calls.contains('copy'), true);
    expect(f.args['copy']!['text'], '492039');
    expect(find.text('Code copied'), findsOneWidget);
    await end(t);
  });

  testWidgets('native lock event returns to the lock screen and clears accounts', (t) async {
    await boot(t);
    await native('locked', null);
    await settle(t, 900);
    expect(find.text('Locked'), findsOneWidget);
    expect(find.text('Example'), findsNothing);
    await shot(t, 'lock_en_light');
    await end(t);
  });

  testWidgets('failed unlock surfaces the native error text', (t) async {
    final f = await boot(t, setup: (f) {
      f.unlockOk = false;
      f.unlockErr = 'SecurityException: needs permission';
    });
    expect(find.text('Locked'), findsOneWidget);
    expect(find.text('SecurityException: needs permission'), findsOneWidget);
    f.unlockOk = true;
    await t.tap(find.text('Unlock'));
    await settle(t, 900);
    expect(find.text('Example'), findsOneWidget);
    await end(t);
  });

  testWidgets('no screen lock fails closed', (t) async {
    final f = await boot(t, setup: (f) => f.secure = false);
    expect(find.text('Set a screen lock'), findsOneWidget);
    expect(f.calls.contains('unlock'), false);
    expect(f.calls.contains('list'), false);
    await end(t);
  });

  testWidgets('manual add sends the typed fields and shows native errors', (t) async {
    final f = await boot(t, setup: (f) => f.addResult = 'dup');
    await t.tap(find.text('Add account').last);
    await settle(t, 600);
    await t.tap(find.text('Manual'));
    await settle(t, 400);
    final fields = find.byType(TextField);
    await t.enterText(fields.at(0), 'Svc');
    await t.enterText(fields.at(1), 'me');
    await t.enterText(fields.at(2), 'JBSWY3DPEHPK3PXP');
    await t.tap(find.text('SHA-256'));
    await settle(t, 300);
    await shot(t, 'add_en_light');
    await t.tap(find.text('Save'));
    await settle(t, 400);
    expect(f.args['add']!['issuer'], 'Svc');
    expect(f.args['add']!['secret'], 'JBSWY3DPEHPK3PXP');
    expect(f.args['add']!['algo'], 'SHA256');
    expect(f.args['add']!['type'], 'totp');
    expect(find.text('This account is already added.'), findsOneWidget);
    await end(t);
  });

  testWidgets('hotp next button, reveal and delete confirmation', (t) async {
    final f = await boot(t);
    await t.tap(find.bySemanticsLabel('Next code'));
    await t.pump();
    expect(f.calls.contains('hotpNext'), true);
    expect(f.args['hotpNext']!['id'], '2');
    await t.tap(find.bySemanticsLabel('Options').first);
    await settle(t, 500);
    await t.tap(find.text('Show setup key'));
    await settle(t, 300);
    expect(find.text('JBSWY3DPEHPK3PXP'), findsOneWidget);
    expect(f.args['reveal']!['id'], '1');
    await shot(t, 'detail_en_light');
    await t.tap(find.text('Delete account'));
    await settle(t, 300);
    expect(f.calls.contains('delete'), false);
    await t.tap(find.text('Delete account'));
    await settle(t, 600);
    expect(f.calls.contains('delete'), true);
    await end(t);
  });

  testWidgets('export validates passwords then calls native export', (t) async {
    final f = await boot(t);
    await t.tap(find.byIcon(CupertinoIcons.gear_alt_fill));
    await settle(t, 600);
    await shot(t, 'settings_en_light');
    await t.tap(find.text('Export encrypted backup'));
    await settle(t, 600);
    final fields = find.byType(TextField);
    await t.enterText(fields.at(0), 'short');
    await t.enterText(fields.at(1), 'short');
    await t.tap(find.text('Choose where to save'));
    await t.pump();
    expect(find.text('Use at least 10 characters.'), findsOneWidget);
    await t.enterText(fields.at(0), 'longenoughpassword');
    await t.enterText(fields.at(1), 'differentpassword');
    await t.tap(find.text('Choose where to save'));
    await t.pump();
    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(f.calls.contains('export'), false);
    await t.enterText(fields.at(1), 'longenoughpassword');
    await t.tap(find.text('Choose where to save'));
    await settle(t, 600);
    expect(f.args['export']!['pw'], 'longenoughpassword');
    await native('exported', true);
    await settle(t, 400);
    expect(find.text('Backup saved'), findsOneWidget);
    await end(t);
  });

  testWidgets('import: picked event opens password page, wrong then right password', (t) async {
    final f = await boot(t);
    await t.tap(find.byIcon(CupertinoIcons.gear_alt_fill));
    await settle(t, 600);
    await t.tap(find.text('Import encrypted backup'));
    await t.pump();
    expect(f.calls.contains('pickImport'), true);
    await native('picked', 'ok');
    await settle(t, 800);
    expect(find.text('Enter the backup password.'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'wrongpassword');
    await t.tap(find.text('Import').last);
    await settle(t, 300);
    expect(find.text('Wrong password or damaged file.'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'rightpassword');
    await t.tap(find.text('Import').last);
    await settle(t, 800);
    expect(find.text('Added: 3'), findsOneWidget);
    await end(t);
  });

  testWidgets('import too big message', (t) async {
    await boot(t);
    await native('picked', 'big');
    await settle(t, 400);
    expect(find.text('File is too large for a backup.'), findsOneWidget);
    await end(t);
  });

  testWidgets('google migration link is sent to native and result shown', (t) async {
    final f = await boot(t);
    await t.tap(find.byIcon(CupertinoIcons.gear_alt_fill));
    await settle(t, 600);
    await t.tap(find.text('Move from Google Authenticator'));
    await settle(t, 600);
    await t.enterText(find.byType(TextField), 'otpauth-migration://offline?data=FAKE');
    await t.tap(find.text('Import accounts'));
    await settle(t, 800);
    expect(f.args['migrate']!['link'], 'otpauth-migration://offline?data=FAKE');
    expect(find.textContaining('Added: 2'), findsOneWidget);
    await end(t);
  });

  testWidgets('unreadable vault needs two taps before erase', (t) async {
    final f = await boot(t, setup: (f) => f.vaultError = true);
    expect(find.text('The saved data could not be read.'), findsOneWidget);
    expect(find.text('Add account'), findsNothing);
    await shot(t, 'vaulterror_en_light');
    await t.tap(find.text('Erase unreadable data'));
    await settle(t, 300);
    expect(f.calls.contains('resetVault'), false);
    await t.tap(find.text('Erase and start fresh'));
    await settle(t, 600);
    expect(f.calls.contains('resetVault'), true);
    await end(t);
  });

  testWidgets('dark theme, Arabic and Japanese persist through native prefs', (t) async {
    final f = await boot(t);
    await t.tap(find.byIcon(CupertinoIcons.gear_alt_fill));
    await settle(t, 600);
    await t.tap(find.text('Dark'));
    await settle(t, 500);
    expect(f.prefs['theme'], 'dark');
    await t.tap(find.text('العربية'));
    await settle(t, 600);
    expect(f.prefs['lang'], 'ar');
    expect(find.text('الإعدادات'), findsOneWidget);
    expect(Directionality.of(t.element(find.text('الإعدادات'))), TextDirection.rtl);
    await shot(t, 'settings_ar_dark');
    await t.tap(find.text('日本語'));
    await settle(t, 600);
    expect(find.text('設定'), findsOneWidget);
    await shot(t, 'settings_ja_dark');
    await t.tap(find.byIcon(CupertinoIcons.back));
    await settle(t, 600);
    await shot(t, 'home_ja_dark');
    await end(t);
  });
}
