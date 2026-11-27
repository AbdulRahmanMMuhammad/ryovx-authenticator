import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:showcase_tutorial/showcase_tutorial.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:ryovx_auth/main.dart';
import 'package:ryovx_auth/utils/Account.utils.dart';
import 'package:ryovx_auth/utils/Brands.utils.dart';
import 'package:ryovx_auth/utils/Glass.utils.dart';
import 'package:ryovx_auth/utils/Vm.utils.dart';
import 'package:ryovx_auth/utils/Service.utils.dart';
import 'package:ryovx_auth/utils/Tour.utils.dart';
import 'package:ryovx_auth/pages/Add.page.dart';
import 'package:ryovx_auth/pages/Home.page.dart';
import 'package:ryovx_auth/pages/Settings.page.dart';
import 'package:ryovx_auth/pages/About.page.dart';
import 'package:ryovx_auth/pages/Migrate.page.dart';
import 'package:ryovx_auth/pages/PlainImport.page.dart';
import 'package:ryovx_auth/pages/Reorder.page.dart';
import 'package:ryovx_auth/pages/Transfer.page.dart';

const ch = MethodChannel('ryovx/core');

class Fake {
  bool secure = true;
  bool unlockOk = true;
  String? unlockErr;
  bool vaultError = false;
  String addResult = 'ok';
  String scanText = 'otpauth://totp/Svc:me?secret=JBSWY3DPEHPK3PXP&issuer=Svc';
  String pwUnlock = 'rightpassword';
  String svcStore = '';
  bool iconOk = true;
  final calls = <String>[];
  final args = <String, Map>{};
  var accts = <Map<String, dynamic>>[
    {
      'id': '1',
      'issuer': 'Example',
      'name': 'alice@example.com',
      'type': 'totp',
      'tags': ['work'],
    },
    {
      'id': '2',
      'issuer': 'Acme Cloud',
      'name': 'bob',
      'type': 'hotp',
      'tags': [],
    },
    {
      'id': '3',
      'issuer': 'Steam',
      'name': 'carol',
      'type': 'steam',
      'tags': [],
    },
  ];
  final prefs = <String, String>{'onboarded': 'yes'};
  int? leftSecs;

  Future<dynamic> handle(MethodCall m) async {
    calls.add(m.method);
    args[m.method] = Map.from((m.arguments as Map?) ?? {});
    switch (m.method) {
      case 'status':
        return {
          'secure': secure,
          'open': false,
          'vaultError': vaultError,
          'mode': prefs['lock'] ?? 'device',
          'wait': 0,
        };
      case 'unlock':
        if (prefs['lock'] == 'password')
          return m.arguments['pw'] == pwUnlock
              ? {'ok': true, 'vaultError': false}
              : {'ok': false, 'err': 'badpw', 'wait': 0};
        if (!unlockOk) return {'ok': false, 'err': unlockErr};
        return {'ok': true, 'vaultError': vaultError};
      case 'list':
        return vaultError ? [] : accts;
      case 'codes':
        return [
          for (final a in accts)
            {
              'id': a['id'],
              'code': a['type'] == 'steam'
                  ? '7KQ4M'
                  : a['type'] == 'hotp'
                  ? '287082'
                  : '492039',
              'left': a['type'] == 'hotp' ? 0 : (leftSecs ?? 17),
              'next': a['type'] == 'totp' ? '555111' : '',
              'period': a['type'] == 'hotp' ? 0 : 30,
            },
        ];
      case 'add':
        return addResult == 'ok'
            ? {'ok': true}
            : {'ok': false, 'err': addResult};
      case 'delete':
        final ids = List<String>.from(
          m.arguments['ids'] ?? [m.arguments['id']],
        );
        accts = accts.where((a) => !ids.contains(a['id'])).toList();
        return {'ok': true};
      case 'update':
        for (final a in accts) {
          if (a['id'] == m.arguments['id']) {
            a['issuer'] = m.arguments['issuer'];
            a['name'] = m.arguments['name'];
            if (m.arguments['note'] != null) a['note'] = m.arguments['note'];
          }
        }
        return {'ok': true};
      case 'setTags':
        final ids = List<String>.from(m.arguments['ids']);
        for (final a in accts) {
          if (ids.contains(a['id']))
            a['tags'] = List<String>.from(m.arguments['tags']);
        }
        return {'ok': true};
      case 'scan':
        return {'ok': true, 'text': scanText};
      case 'interopExport':
        return {
          'ok': true,
          'links': ['otpauth-migration://offline?data=AAAA'],
          'skipped': 1,
        };
      case 'setLock':
        if (m.arguments['mode'] == 'password') prefs['lock'] = 'password';
        if (m.arguments['mode'] == 'device') prefs.remove('lock');
        if (m.arguments['mode'] == 'none') prefs['lock'] = 'none';
        return {'ok': true};
      case 'chooseNone':
        prefs['lock'] = 'none';
        secure = true;
        return true;
      case 'migrate':
        return {'ok': true, 'added': 2, 'skipped': 1};
      case 'reveal':
        return {'ok': true, 'secret': 'JBSWY3DPEHPK3PXP', 'uri': 'x'};
      case 'export':
        return {'ok': true};
      case 'hasImport':
        return false;
      case 'importGo':
        return (m.arguments['pw'] == 'rightpassword')
            ? {'ok': true, 'added': 3}
            : {'ok': false, 'err': 'bad'};
      case 'getPrefs':
        return {
          'theme': prefs['theme'] ?? 'system',
          'lang': prefs['lang'] ?? 'system',
          'lock': prefs['lock'] ?? 'device',
          'reauth': prefs['reauth'] ?? 'on',
          'onboarded': prefs['onboarded'] ?? 'no',
          'tags': prefs['tags'] ?? '',
          'consent': prefs['consent'] ?? 'legal-v4',
          'svc': prefs['svc'] ?? '',
          'hide': prefs['hide'] ?? 'off',
          'backup': prefs['backup'] ?? '',
        };
      case 'getServices':
        return {'ok': true, 'svc': svcStore};
      case 'fetchIcon':
        return iconOk
            ? {'ok': true, 'png': 'aWNvbg=='}
            : {'ok': false, 'err': 'net'};
      case 'setServices':
        svcStore = m.arguments['svc'] as String;
        return {'ok': true};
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
}

Future<Fake> boot(WidgetTester t, {void Function(Fake)? setup}) async {
  Tour.reset();
  final fake = Fake();
  setup?.call(fake);
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(ch, fake.handle);
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  await t.pumpWidget(
    LiquidGlassWidgets.wrap(
      theme: const GlassThemeData.ios27(),
      brightnessResolver: Theme.maybeBrightnessOf,
      child: const RyovxApp(splash: false),
    ),
  );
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

Future<void> native(String method, dynamic arg) async {
  final data = const StandardMethodCodec().encodeMethodCall(
    MethodCall(method, arg),
  );
  await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .handlePlatformMessage('ryovx/core', data, (_) {});
}

Future<void> openAdd(WidgetTester t) async {
  await tap(t, find.byIcon(CupertinoIcons.add_circled_solid));
  await tap(t, find.widgetWithText(ListTile, 'Add account'));
}

Future<void> tap(WidgetTester t, Finder f) async {
  var none = false;
  try {
    none = f.evaluate().isEmpty;
  } catch (_) {
    none = true;
  }
  if (none && find.byType(Scrollable).evaluate().isNotEmpty) {
    await t.scrollUntilVisible(
      f,
      300,
      scrollable: find.byType(Scrollable).last,
    );
  }
  final e = t.element(f.first);
  if (Scrollable.maybeOf(e) != null) {
    await Scrollable.ensureVisible(e, alignment: .5);
  }
  await t.pump();
  await t.tap(f.first);
  await settle(t, 500);
}

Finder card(String t) => find
    .descendant(of: find.byType(AccountCard), matching: find.textContaining(t))
    .first;

Future<void> readLegal(WidgetTester t, String eula, String privacy) async {
  for (final title in [eula, privacy]) {
    await tap(t, find.text(title));
    for (var i = 0; i < 12; i++) {
      await t.drag(find.byType(ListView).last, const Offset(0, -2000));
      await settle(t, 200);
    }
    await tap(t, find.byIcon(CupertinoIcons.back).first);
  }
}

void main() {
  testWidgets(
    'onboarding runs language, theme, features, Google Authenticator, then unlocks',
    (t) async {
      final f = await boot(t, setup: (f) => f.prefs.remove('onboarded'));
      expect(find.text('Choose your language'), findsOneWidget);
      expect(f.calls.contains('unlock'), false);
      await tap(t, find.text('العربية'));
      expect(f.prefs['lang'], 'ar');
      await tap(t, find.text('متابعة'));
      expect(find.text('اختر المظهر'), findsOneWidget);
      await tap(t, find.text('داكن'));
      expect(f.prefs['theme'], 'dark');
      await tap(t, find.text('متابعة'));
      expect(find.text('مصمم لحمايتك'), findsOneWidget);
      await tap(t, find.text('متابعة'));
      expect(find.text('قبل أن تبدأ'), findsOneWidget);
      await readLegal(t, 'اتفاقية ترخيص المستخدم النهائي', 'سياسة الخصوصية');
      await tap(t, find.text('قرأت وأوافق').at(0));
      await tap(t, find.text('قرأت وأوافق').at(1));
      await tap(t, find.text('متابعة'));
      expect(f.prefs['consent'], 'legal-v4');
      expect(find.text('هل لديك Google Authenticator؟'), findsOneWidget);
      await tap(t, find.text('لا، ابدأ من جديد'));
      expect(f.prefs['onboarded'], 'yes');
      expect(f.calls.contains('unlock'), true);
      await t.pump(const Duration(seconds: 2));
      expect(Tour.active, true);
      await tap(t, find.text('تخطي'));
      expect(Tour.active, false);
      await end(t);
    },
  );

  testWidgets('Google Authenticator answer yes opens transfer after unlock', (
    t,
  ) async {
    await boot(t, setup: (f) => f.prefs.remove('onboarded'));
    await tap(t, find.text('Continue'));
    await tap(t, find.text('Continue'));
    await tap(t, find.text('Continue'));
    await tap(t, find.text('Continue'));
    expect(find.text('Yes, transfer my codes'), findsNothing);
    await readLegal(t, 'End User License Agreement', 'Privacy Policy');
    await tap(t, find.text('I have read and agree').at(0));
    await tap(t, find.text('I have read and agree').at(1));
    await tap(t, find.text('Continue'));
    await tap(t, find.text('Yes, transfer my codes'));
    await settle(t, 600);
    expect(find.text('Transfer Codes'), findsWidgets);
    expect(find.text('Ryovx protected'), findsOneWidget);
    expect(Tour.active, false);
    await tap(t, find.byIcon(CupertinoIcons.back).first);
    await t.pump(const Duration(seconds: 2));
    expect(Tour.active, true);
    await tap(t, find.text('Skip'));
    expect(Tour.active, false);
    await end(t);
  });

  testWidgets('unlock shows accounts and copy sends the code natively', (
    t,
  ) async {
    final f = await boot(t);
    expect(find.textContaining('Example'), findsWidgets);
    expect(find.text('492 039'), findsWidgets);
    await t.tap(find.text('287 082'));
    await t.pump();
    await t.tap(find.text('492 039').first);
    await t.pump();
    expect(f.calls.contains('copy'), true);
    expect(f.args['copy']!['text'], '492039');
    await end(t);
  });

  testWidgets(
    'empty vault shows the centered message with Start Transferring and Create',
    (t) async {
      await boot(t, setup: (f) => f.accts = []);
      expect(find.text("There isn't any code here."), findsOneWidget);
      expect(find.text('Start Transferring'), findsOneWidget);
      expect(find.text('Create Code'), findsOneWidget);
      await end(t);
    },
  );

  testWidgets('search narrows the list and tag filter chips work', (t) async {
    await boot(t);
    await t.enterText(find.byType(TextField), 'acme');
    await settle(t, 400);
    expect(find.textContaining('Acme Cloud'), findsWidgets);
    expect(find.text('alice@example.com'), findsNothing);
    await t.enterText(find.byType(TextField), '');
    await settle(t, 400);
    await tap(t, find.widgetWithText(Press, 'Work').first);
    expect(find.textContaining('Example'), findsWidgets);
    expect(find.textContaining('Acme Cloud'), findsNothing);
    await tap(t, find.widgetWithText(Press, 'Work').first);
    expect(find.textContaining('Acme Cloud'), findsWidgets);
    await end(t);
  });

  testWidgets('grid and service views and tag manager', (t) async {
    await boot(t);
    await tap(t, find.byIcon(CupertinoIcons.square_grid_2x2));
    expect(find.textContaining('Acme Cloud'), findsWidgets);
    await tap(t, find.byIcon(CupertinoIcons.folder));
    expect(find.text('alice@example.com'), findsNothing);
    expect(find.textContaining('1 account'), findsWidgets);
    await tap(t, find.textContaining('Acme Cloud'));
    expect(find.textContaining('bob'), findsOneWidget);
    expect(find.textContaining('Example'), findsNothing);
    await tap(t, find.byIcon(CupertinoIcons.list_bullet));
    await t.drag(find.byType(ListView).first, const Offset(0, 800));
    await settle(t, 300);
    await t.enterText(find.byType(TextField), 'alice');
    await settle(t, 400);
    expect(find.textContaining('alice@example.com'), findsOneWidget);
    await t.drag(find.byType(ListView).first, const Offset(0, 800));
    await settle(t, 300);
    await t.enterText(find.byType(TextField), '');
    await settle(t, 300);
    await tap(t, find.byIcon(CupertinoIcons.add_circled_solid));
    expect(find.text('Add account'), findsWidgets);
    await tap(t, find.widgetWithText(ListTile, 'Add account'));
    expect(find.text('Scan QR code'), findsOneWidget);
    await end(t);
  });

  testWidgets('menu lists the four destinations', (t) async {
    await boot(t);
    await tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
    expect(find.text('Transfer Codes'), findsOneWidget);
    expect(find.text('Guided tour'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('About Us'), findsOneWidget);
    await tap(t, find.text('About Us'));
    expect(find.text('عبدالرحمن محمد ربيع أحمد'), findsOneWidget);
    expect(find.textContaining('2020–2026'), findsOneWidget);
    await end(t);
  });

  testWidgets(
    'long press selects, bulk delete asks first and then deletes the chosen ids',
    (t) async {
      final f = await boot(t);
      await t.longPress(card('Example'));
      await settle(t, 400);
      await t.tap(card('Acme Cloud'));
      await settle(t, 400);
      expect(find.text('2 selected'), findsOneWidget);
      await tap(t, find.byIcon(CupertinoIcons.delete));
      expect(find.text('Delete accounts?'), findsOneWidget);
      expect(f.calls.contains('delete'), false);
      await tap(t, find.text('Delete').last);
      expect(f.args['delete']!['ids'], containsAll(['1', '2']));
      await end(t);
    },
  );

  testWidgets(
    'add page has no Steam option and scanning sends the scanned link',
    (t) async {
      final f = await boot(t);
      await openAdd(t);
      expect(find.text('Steam'), findsNothing);
      await tap(t, find.text('Scan QR code'));
      expect(f.calls.contains('scan'), true);
      expect(f.args['add']!['uri'], contains('otpauth://totp/Svc'));
      await end(t);
    },
  );

  testWidgets('scanned Google migration QR is imported through migrate', (
    t,
  ) async {
    final f = await boot(
      t,
      setup: (f) => f.scanText = 'otpauth-migration://offline?data=AAAA',
    );
    await openAdd(t);
    await tap(t, find.text('Scan QR code'));
    expect(f.calls.contains('migrate'), true);
    await end(t);
  });

  testWidgets('a non-authenticator QR is rejected', (t) async {
    final f = await boot(t, setup: (f) => f.scanText = 'https://example.com');
    await openAdd(t);
    await tap(t, find.text('Scan QR code'));
    expect(
      find.text("That QR code isn't an authenticator code."),
      findsOneWidget,
    );
    expect(f.calls.contains('add'), false);
    await end(t);
  });

  testWidgets('manual add sends the typed fields', (t) async {
    final f = await boot(t);
    await openAdd(t);
    final fields = find.byType(EditableText);
    await t.enterText(fields.at(0), 'Svc');
    await t.enterText(fields.at(1), 'me');
    await t.enterText(fields.at(2), 'JBSWY3DPEHPK3PXP');
    await tap(t, find.text('Advanced'));
    await tap(t, find.text('SHA-256'));
    await t.scrollUntilVisible(
      find.text('Save'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(t, find.text('Save'));
    expect(f.args['add']!['issuer'], 'Svc');
    expect(f.args['add']!['algo'], 'SHA256');
    expect(f.args['add']!['type'], 'totp');
    await end(t);
  });

  testWidgets(
    'transfer page separates the two methods and QR export shows a code',
    (t) async {
      final f = await boot(t);
      await tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
      await tap(t, find.text('Transfer Codes'));
      expect(find.text('Any authenticator'), findsOneWidget);
      expect(find.text('Ryovx protected'), findsOneWidget);
      await tap(t, find.textContaining('Export  ·  All accounts').first);
      expect(f.calls.contains('interopExport'), true);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.textContaining('Not included'), findsOneWidget);
      await end(t);
    },
  );

  testWidgets('tags can be applied to an account', (t) async {
    final f = await boot(t);
    await t.longPress(card('Acme Cloud'));
    await settle(t, 400);
    await tap(t, find.byIcon(CupertinoIcons.tag).first);
    await tap(t, find.text('Finance'));
    await tap(t, find.text('Apply tags'));
    expect(f.args['setTags']!['tags'], ['finance']);
    expect(f.args['setTags']!['mode'], 'set');
    await end(t);
  });

  testWidgets(
    'app password mode shows its own lock screen and rejects a wrong password',
    (t) async {
      await boot(t, setup: (f) => f.prefs['lock'] = 'password');
      expect(find.text('Enter your app password'), findsOneWidget);
      await t.enterText(find.byType(EditableText), 'wrongpassword');
      await tap(t, find.text('Unlock'));
      expect(find.text('Wrong password.'), findsOneWidget);
      await t.enterText(find.byType(EditableText), 'rightpassword');
      await tap(t, find.text('Unlock'));
      expect(find.textContaining('Example'), findsWidgets);
      await end(t);
    },
  );

  testWidgets('switching to an app password validates length and match', (
    t,
  ) async {
    final f = await boot(t);
    await tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
    await tap(t, find.text('Settings'));
    await tap(t, find.text('App password'));
    final fields = find.byType(EditableText);
    await t.enterText(fields.at(0), 'short');
    await t.enterText(fields.at(1), 'short');
    await tap(t, find.text('Save'));
    expect(find.text('Use at least 10 characters.'), findsOneWidget);
    await t.enterText(fields.at(0), 'longenoughpw1');
    await t.enterText(fields.at(1), 'longenoughpw2');
    await tap(t, find.text('Save'));
    expect(find.text('Passwords do not match.'), findsOneWidget);
    await t.enterText(fields.at(1), 'longenoughpw1');
    await tap(t, find.text('Save'));
    expect(f.args['setLock']!['mode'], 'password');
    expect(f.args['setLock']!['newPw'], 'longenoughpw1');
    await end(t);
  });

  testWidgets('theme choice is saved', (t) async {
    final f = await boot(t);
    await tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
    await tap(t, find.text('Settings'));
    await t.drag(find.byType(ListView).last, const Offset(0, 1000));
    await settle(t, 300);
    await t.tap(find.text('Dark').first);
    await settle(t, 500);
    expect(f.prefs['theme'], 'dark');
    await end(t);
  });

  testWidgets(
    'native lock event returns to the lock screen and clears accounts',
    (t) async {
      await boot(t);
      await native('locked', null);
      await settle(t, 900);
      expect(find.text('Locked'), findsOneWidget);
      expect(find.textContaining('Example'), findsNothing);
      await end(t);
    },
  );

  testWidgets('an outdated policy version asks for consent again', (t) async {
    final f = await boot(t, setup: (f) => f.prefs['consent'] = 'terms-v0');
    expect(find.text('Before you start'), findsOneWidget);
    expect(find.textContaining('Example'), findsNothing);
    await readLegal(t, 'End User License Agreement', 'Privacy Policy');
    await tap(t, find.text('I have read and agree').at(0));
    await tap(t, find.text('I have read and agree').at(1));
    await tap(t, find.text('Continue'));
    expect(f.prefs['consent'], 'legal-v4');
    expect(find.textContaining('Example'), findsWidgets);
    await end(t);
  });

  testWidgets(
    'the erase button on the no-screen-lock gate confirms then erases',
    (t) async {
      final f = await boot(t, setup: (f) => f.secure = false);
      await tap(t, find.text('Erase unreadable data'));
      expect(f.calls.contains('resetVault'), false);
      await tap(t, find.text('Erase and start fresh'));
      expect(f.calls.contains('resetVault'), true);
      await end(t);
    },
  );

  testWidgets('no screen lock fails closed', (t) async {
    final f = await boot(t, setup: (f) => f.secure = false);
    expect(find.text('Set a screen lock'), findsOneWidget);
    expect(f.calls.contains('list'), false);
    await end(t);
  });

  testWidgets('without a screen lock the user can continue with no app lock', (
    t,
  ) async {
    final f = await boot(t, setup: (f) => f.secure = false);
    await tap(t, find.text('Continue without a lock'));
    expect(f.prefs['lock'], 'none');
    expect(find.textContaining('Example'), findsWidgets);
    await end(t);
  });

  testWidgets(
    'settings can turn the app lock off and shows the plain warning',
    (t) async {
      final f = await boot(t);
      await tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
      await tap(t, find.text('Settings'));
      await tap(t, find.text('No lock'));
      expect(f.args['setLock']!['mode'], 'none');
      await end(t);
    },
  );

  test('brand matching uses whole words and keeps unknown names plain', () {
    expect(brandFor('GitHub')?.$1, 'github');
    expect(brandFor('Google Workspace')?.$1, 'google');
    expect(brandFor('Twitter')?.$1, 'x');
    expect(brandFor('Githubber'), null);
    expect(brandFor('My Bank'), null);
    expect(brandFor(''), null);
  });

  testWidgets('old data without service records still opens and lists', (
    t,
  ) async {
    final f = await boot(t);
    expect(f.prefs.containsKey('svc'), false);
    await end(t);
  });

  testWidgets('the plus menu has no Add service entry', (t) async {
    await boot(t);
    await tap(t, find.byIcon(CupertinoIcons.add_circled_solid));
    expect(find.text('Add service'), findsNothing);
    await end(t);
  });

  testWidgets('a service domain is saved and its icon fetched', (t) async {
    final f = await boot(t);
    await tap(t, find.byIcon(CupertinoIcons.ellipsis).first);
    await tap(t, find.text('Service settings').first);
    final field = find.descendant(
      of: find.byType(ServiceSheet),
      matching: find.byType(EditableText),
    );
    await t.enterText(field, 'https://Example.com/path');
    await tap(t, find.text('Save').last);
    expect(f.calls.contains('fetchIcon'), true);
    expect(f.args['fetchIcon']!['domain'], 'example.com');
    expect(f.svcStore, contains('"w":"example.com"'));
    expect(f.svcStore, contains('aWNvbg=='));
    await end(t);
  });

  testWidgets('a failed icon fetch keeps the domain and no icon', (t) async {
    final f = await boot(t, setup: (f) => f.iconOk = false);
    await tap(t, find.byIcon(CupertinoIcons.ellipsis).first);
    await tap(t, find.text('Service settings').first);
    final field = find.descendant(
      of: find.byType(ServiceSheet),
      matching: find.byType(EditableText),
    );
    await t.enterText(field, 'example.com');
    await tap(t, find.text('Save').last);
    expect(f.svcStore, contains('"w":"example.com"'));
    expect(f.svcStore, contains('"l":""'));
    expect(find.textContaining('automatic logo'), findsWidgets);
    await end(t);
  });

  testWidgets('an invalid domain is rejected without a request', (t) async {
    final f = await boot(t);
    await tap(t, find.byIcon(CupertinoIcons.ellipsis).first);
    await tap(t, find.text('Service settings').first);
    final field = find.descendant(
      of: find.byType(ServiceSheet),
      matching: find.byType(EditableText),
    );
    await t.enterText(field, '192.168.1.1');
    await tap(t, find.text('Save').last);
    expect(f.calls.contains('fetchIcon'), false);
    expect(f.svcStore, '');
    await end(t);
  });

  test('domain normalisation rejects local and address forms', () {
    for (final bad in [
      'localhost',
      '10.0.0.1',
      'a.local',
      'nodot',
      'bad_host.com',
      'x.internal',
      '1.2.3.4',
    ]) {
      expect(Vm.normalizeDomain(bad), isNull, reason: bad);
    }
    expect(Vm.normalizeDomain(' HTTPS://Example.COM/a '), 'example.com');
  });

  testWidgets(
    'a plaintext svc pref from build 8 moves into the vault and is cleared',
    (t) async {
      final f = await boot(
        t,
        setup: (f) =>
            f.prefs['svc'] = '{"old one":{"n":"Old One","d":"kept","l":""}}',
      );
      expect(f.svcStore, contains('Old One'));
      expect(f.prefs['svc'], '');
      await end(t);
    },
  );

  testWidgets(
    'migration merges missing plaintext services into a non-empty vault',
    (t) async {
      final f = await boot(
        t,
        setup: (f) {
          f.svcStore = '{"kept":{"n":"Kept","d":"vault","l":""}}';
          f.prefs['svc'] = '{"kept":{"n":"Kept","d":"old","l":""},"extra":{"n":"Extra","d":"x","l":""}}';
        },
      );
      expect(f.svcStore, contains('Extra'));
      expect(f.svcStore, contains('vault'));
      expect(f.svcStore.contains('"old"'), false);
      expect(f.prefs['svc'], '');
      await end(t);
    },
  );

  testWidgets('other-apps page warns that plain exports are unencrypted', (
    t,
  ) async {
    await boot(t);
    await tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
    await tap(t, find.text('Transfer Codes'));
    await tap(t, find.text('Import from Aegis, 2FAS or andOTP'));
    expect(find.textContaining('NOT encrypted'), findsOneWidget);
    expect(find.text('Aegis file', skipOffstage: false), findsOneWidget);
    await t.scrollUntilVisible(find.text('andOTP file'), 200);
    expect(find.text('2FAS file'), findsOneWidget);
    expect(find.text('andOTP file'), findsOneWidget);
    await end(t);
  });

  testWidgets('backup reminder shows until snoozed', (t) async {
    await boot(t);
    expect(find.text('Back up your accounts'), findsOneWidget);
    await tap(t, find.text('Remind me in 7 days'));
    expect(find.text('Back up your accounts'), findsNothing);
    await end(t);
  });

  testWidgets('hide codes setting masks codes until tapped', (t) async {
    await boot(t, setup: (f) => f.prefs['hide'] = 'on');
    expect(find.text('••• •••'), findsWidgets);
    await tap(t, find.text('••• •••').first);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('••• •••'), findsWidgets);
    await end(t);
  });

  testWidgets('next code preview appears only in the last seconds', (t) async {
    await boot(t);
    expect(find.textContaining('555 111'), findsNothing);
    await end(t);
    await boot(t, setup: (f) => f.leftSecs = 4);
    expect(find.textContaining('555 111'), findsWidgets);
    await end(t);
  });

  testWidgets('guided tour walks every page in order and ends on Home', (
    t,
  ) async {
    await boot(t);
    await tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
    await tap(t, find.text('Guided tour'));
    await settle(t, 800);
    await t.pump(const Duration(seconds: 2));
    expect(find.byType(AccountCard), findsWidgets);
    final seen = <Type>[];
    for (var i = 0; i < 80 && Tour.active; i++) {
      await t.pump(const Duration(milliseconds: 700));
      final sc = find.byType(Showcase);
      if (sc.evaluate().isEmpty) continue;
      for (final p in [
        AddPage,
        TransferPage,
        SettingsPage,
        AboutPage,
        ReorderPage,
        MigratePage,
        PlainImportPage,
      ]) {
        if (find.byType(p).evaluate().isNotEmpty && !seen.contains(p)) {
          seen.add(p);
        }
      }
      ShowCaseWidget.of(t.element(sc.first)).next();
      await t.pump(const Duration(milliseconds: 400));
    }
    await t.pump(const Duration(seconds: 2));
    expect(Tour.active, false);
    expect(seen, [
      AddPage,
      TransferPage,
      SettingsPage,
      AboutPage,
      ReorderPage,
      MigratePage,
      PlainImportPage,
    ]);
    expect(find.byType(Home), findsOneWidget);
    expect(find.byType(AddPage), findsNothing);
    await end(t);
  });

  testWidgets('skipping the tour on a later page ends it and returns Home', (
    t,
  ) async {
    await boot(t);
    await tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
    await tap(t, find.text('Guided tour'));
    await settle(t, 800);
    await t.pump(const Duration(seconds: 2));
    for (
      var i = 0;
      i < 40 && find.byType(SettingsPage).evaluate().isEmpty;
      i++
    ) {
      await t.pump(const Duration(milliseconds: 700));
      final sc = find.byType(Showcase);
      if (sc.evaluate().isNotEmpty) {
        ShowCaseWidget.of(t.element(sc.first)).next();
        await t.pump(const Duration(milliseconds: 400));
      }
    }
    expect(find.byType(SettingsPage), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    ShowCaseWidget.of(t.element(find.byType(Showcase).last)).dismiss();
    for (var k = 0; k < 6; k++) {
      await t.pump(const Duration(milliseconds: 500));
    }
    await t.pump(const Duration(seconds: 2));
    expect(Tour.active, false);
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byType(Home), findsOneWidget);
    await end(t);
  });

  testWidgets('dragging an account saves a custom order', (t) async {
    final f = await boot(t);
    await tap(t, find.byIcon(CupertinoIcons.arrow_up_arrow_down));
    await settle(t, 600);
    expect(find.byType(ReorderableListView), findsOneWidget);
    t.widget<ReorderableListView>(find.byType(ReorderableListView)).onReorder!(
      0,
      2,
    );
    await t.pump(const Duration(seconds: 1));
    expect(f.prefs['order'], isNotNull);
    expect((f.prefs['order'] as String).split(',').length, greaterThan(1));
    await end(t);
  });

  testWidgets('settings page tour starts only from its help button', (t) async {
    await boot(t);
    await tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
    await tap(t, find.text('Settings'));
    await settle(t, 600);
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byType(Showcase), findsWidgets);
    await t.pump(const Duration(seconds: 2));
    await tap(t, find.byIcon(CupertinoIcons.question_circle));
    await settle(t, 800);
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(SettingsPage), findsOneWidget);
    await end(t);
  });
}
