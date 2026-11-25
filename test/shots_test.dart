import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'flow_test.dart' as ft;

Future<ByteData> f(String p) async =>
    ByteData.view((await File(p).readAsBytes()).buffer);

Future<void> fonts() async {
  final home = Platform.environment['HOME'];
  final base = '$home/flutter/bin/cache/artifacts/material_fonts';
  final r = FontLoader('Roboto')
    ..addFont(f('$base/Roboto-Regular.ttf'))
    ..addFont(f('$base/Roboto-Medium.ttf'))
    ..addFont(f('$base/Roboto-Bold.ttf'));
  await r.load();
  final ar = FontLoader('NotoSansArabic')
    ..addFont(f('/usr/share/fonts/truetype/noto/NotoKufiArabic-Regular.ttf'))
    ..addFont(f('/usr/share/fonts/truetype/noto/NotoKufiArabic-Bold.ttf'));
  await ar.load();
  final jp = FontLoader('NotoSansJP')
    ..addFont(f('/usr/share/fonts/truetype/droid/DroidSansFallbackFull.ttf'));
  await jp.load();
  final dir = Directory(
    '$home/.pub-cache/hosted/pub.dev/cupertino_icons-1.0.9',
  );
  final ci = FontLoader('packages/cupertino_icons/CupertinoIcons')
    ..addFont(f('${dir.path}/assets/CupertinoIcons.ttf'));
  await ci.load();
  final ic = FontLoader('MaterialIcons')
    ..addFont(f('$base/MaterialIcons-Regular.otf'));
  await ic.load();
}

Future<void> shot(WidgetTester t, String n) async {
  await ft.settle(t, 900);
  await t.runAsync(() => Future.delayed(const Duration(milliseconds: 400)));
  await t.pump();
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('../shots/$n.png'),
  );
}

Future<void> back(WidgetTester t) =>
    ft.tap(t, find.byIcon(CupertinoIcons.back).first);
Future<void> menuTo(WidgetTester t, String label) async {
  await t.drag(find.byType(ListView).first, const Offset(0, 1500));
  await ft.settle(t, 300);
  await ft.tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
  await ft.tap(t, find.text(label));
}

void main() {
  setUpAll(fonts);
  testWidgets('en dark', (t) async {
    final f0 = await ft.boot(
      t,
      setup: (f) {
        f.prefs.remove('onboarded');
        f.prefs['theme'] = 'dark';
      },
    );
    await shot(t, '01_onboarding_language');
    await ft.tap(t, find.text('Continue'));
    await shot(t, '02_onboarding_theme');
    await ft.tap(t, find.text('Continue'));
    await shot(t, '03_onboarding_features');
    await ft.tap(t, find.text('Continue'));
    await shot(t, '04_onboarding_terms');
    await ft.tap(t, find.text('I have read and agree'));
    await ft.tap(t, find.text('Continue'));
    await shot(t, '05_onboarding_google');
    await ft.tap(t, find.text('No, start fresh'));
    await shot(t, '06_home_list');
    await ft.tap(t, find.byIcon(CupertinoIcons.square_grid_2x2));
    await shot(t, '07_home_grid');
    await ft.tap(t, find.byIcon(CupertinoIcons.folder));
    await shot(t, '08_home_services');
    await ft.tap(t, find.text('Acme Cloud'));
    await shot(t, '09_service_open');
    await ft.tap(t, find.byIcon(CupertinoIcons.list_bullet));
    await t.drag(find.byType(ListView).first, const Offset(0, 800));
    await ft.tap(t, find.byIcon(CupertinoIcons.tag).first);
    await shot(t, '10_tag_manager');
    await t.tapAt(const Offset(180, 40));
    await ft.settle(t, 500);
    await ft.tap(t, find.byIcon(CupertinoIcons.add_circled_solid));
    await shot(t, '11_plus_menu');
    await ft.tap(t, find.widgetWithText(ListTile, 'Add account'));
    await shot(t, '12_add_account');
    await back(t);
    await menuTo(t, 'Transfer Codes');
    await shot(t, '13_transfer');
    await ft.tap(t, find.textContaining('Export  ·  All accounts').first);
    await shot(t, '14_qr_export');
    f0.accts = [];
    await ft.end(t);
  });
  testWidgets('en brand icons and add service', (t) async {
    await ft.boot(
      t,
      setup: (f) {
        f.prefs['theme'] = 'dark';
        f.svcStore = '{"acme books":{"n":"Acme Books","d":"Accounting for the studio","l":""}}';
        f.accts = [
          for (final e in [
            ['GitHub', 'dev@example.com'],
            ['Google', 'me@example.com'],
            ['Microsoft', 'work@example.com'],
            ['Steam', 'player1'],
            ['Spotify', 'family'],
            ['Binance', 'trader'],
            ['Local Bank', 'saver'],
          ])
            {
              'id': e[0],
              'issuer': e[0],
              'name': e[1],
              'type': 'totp',
              'tags': [],
            },
        ];
      },
    );
    await shot(t, '20_brand_list');
    await ft.tap(t, find.byIcon(CupertinoIcons.folder));
    await shot(t, '21_brand_services');
    await shot(t, '22_services_view');
    await ft.end(t);
  });
  testWidgets('en light pages', (t) async {
    await ft.boot(t, setup: (f) => f.prefs['theme'] = 'light');
    await shot(t, '15_home_light');
    await ft.tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
    await shot(t, '16_menu');
    await ft.tap(t, find.text('How it works'));
    await shot(t, '17_how_it_works');
    await back(t);
    await menuTo(t, 'Settings');
    await shot(t, '18_settings');
    await back(t);
    await menuTo(t, 'About Us');
    await shot(t, '19_about');
    await ft.end(t);
    await ft.boot(
      t,
      setup: (f) {
        f.prefs['theme'] = 'light';
        f.accts = [];
      },
    );
    await shot(t, '20_empty_state');
    await ft.end(t);
  });
  testWidgets('ar and ja', (t) async {
    await ft.boot(
      t,
      setup: (f) {
        f.prefs['lang'] = 'ar';
        f.prefs['theme'] = 'dark';
      },
    );
    await shot(t, '21_ar_home');
    await ft.tap(t, find.byIcon(CupertinoIcons.square_grid_2x2));
    await shot(t, '22_ar_grid');
    await ft.tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
    await shot(t, '23_ar_menu');
    await ft.end(t);
    await ft.boot(
      t,
      setup: (f) {
        f.prefs['lang'] = 'ar';
        f.accts = [];
      },
    );
    await shot(t, '24_ar_empty');
    await ft.end(t);
    await ft.boot(
      t,
      setup: (f) {
        f.prefs['lang'] = 'ja';
        f.prefs['theme'] = 'dark';
      },
    );
    await shot(t, '25_ja_home');
    await ft.end(t);
  });
  testWidgets('extra pages', (t) async {
    await ft.boot(t, setup: (f) => f.prefs['theme'] = 'dark');
    await ft.tap(t, find.byIcon(CupertinoIcons.ellipsis).first);
    await shot(t, '26_account_detail');
    await t.tapAt(const Offset(180, 40));
    await ft.settle(t, 500);
    await t.longPress(ft.card('Example'));
    await shot(t, '27_multiselect');
    await t.drag(find.byType(ListView).first, const Offset(0, 800));
    await ft.settle(t, 500);
    await ft.tap(t, find.byIcon(CupertinoIcons.delete).first);
    await shot(t, '28_delete_confirm');
    await ft.end(t);
    await ft.boot(t, setup: (f) => f.prefs['theme'] = 'dark');
    await menuTo(t, 'Transfer Codes');
    await ft.tap(t, find.text('Paste a link'));
    await shot(t, '29_import_link');
    await ft.end(t);
    await ft.boot(
      t,
      setup: (f) {
        f.prefs['theme'] = 'dark';
        f.prefs['lock'] = 'password';
      },
    );
    await shot(t, '30_password_lock');
    await ft.end(t);
    await ft.boot(
      t,
      setup: (f) {
        f.prefs['theme'] = 'dark';
        f.prefs['lock'] = 'none';
      },
    );
    await menuTo(t, 'Settings');
    await shot(t, '31_settings_no_lock');
    await ft.end(t);
    await ft.boot(
      t,
      setup: (f) {
        f.prefs['theme'] = 'dark';
        f.prefs['lang'] = 'ja';
      },
    );
    await menuTo(t, '私たちについて');
    await shot(t, '32_ja_about');
    await ft.end(t);
  });
  testWidgets('zh ru and tutorial', (t) async {
    for (final c in [
      ('zh', '关于我们', '使用说明'),
      ('ru', 'О нас', 'Как это работает'),
    ]) {
      await ft.boot(
        t,
        setup: (f) {
          f.prefs['lang'] = c.$1;
          f.prefs['theme'] = 'dark';
        },
      );
      await shot(t, '40_${c.$1}_home');
      await ft.tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
      await ft.tap(t, find.text(c.$3));
      await shot(t, '41_${c.$1}_how');
      await back(t);
      await menuTo(t, c.$2);
      await shot(t, '42_${c.$1}_about');
      await ft.end(t);
    }
    await ft.boot(t, setup: (f) => f.prefs['theme'] = 'dark');
    await ft.tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
    await ft.tap(t, find.text('How it works'));
    await shot(t, '43_en_how_new');
    await t.drag(find.byType(ListView).first, const Offset(0, -700));
    await ft.settle(t, 300);
    await ft.tap(t, find.text('Add an account'));
    await shot(t, '44_en_tutorial');
    await ft.end(t);
  });
  testWidgets('domain settings and separate legal pages', (t) async {
    await ft.boot(t, setup: (f) => f.prefs['theme'] = 'dark');
    await ft.tap(t, find.byIcon(CupertinoIcons.folder));
    await t.longPress(find.text('Acme Cloud'));
    await ft.settle(t, 600);
    await shot(t, '50_service_settings');
    await t.enterText(find.byType(EditableText).last, 'example.com');
    await ft.settle(t, 300);
    await shot(t, '54_service_settings_filled');
    await t.tapAt(const Offset(180, 40));
    await ft.settle(t, 500);
    await menuTo(t, 'About Us');
    await shot(t, '51_about_legal_links');
    await ft.tap(t, find.text('End User License Agreement'));
    await shot(t, '52_eula_page');
    await back(t);
    await ft.tap(t, find.text('Privacy Policy'));
    await shot(t, '53_privacy_page');
    await ft.end(t);
  });
  testWidgets('tour step', (t) async {
    await ft.boot(t, setup: (f) => f.prefs['theme'] = 'dark');
    await ft.tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
    await ft.tap(t, find.text('How it works'));
    await ft.settle(t, 800);
    await t.tap(find.text('Start the guided tour'));
    await ft.settle(t, 600);
    await t.pump(const Duration(seconds: 1));
    await shot(t, '55_tour_step_search');
    await ft.end(t);
  });
  for (final lang in ['en', 'ar', 'ja']) {
    testWidgets('page tours $lang', (t) async {
      final names = {
        'en': ['Transfer Codes', 'Settings'],
        'ar': ['نقل الرموز', 'الإعدادات'],
        'ja': ['コードを移行', '設定'],
      }[lang]!;
      await ft.boot(
        t,
        setup: (f) {
          f.prefs['theme'] = 'dark';
          f.prefs['lang'] = lang;
        },
      );
      await t.drag(find.byType(ListView).first, const Offset(0, 800));
      await ft.settle(t, 300);
      await ft.tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
      await ft.tap(t, find.text(names[0]));
      await ft.settle(t, 800);
      await t.tap(find.byIcon(CupertinoIcons.question_circle));
      await ft.settle(t, 600);
      await t.pump(const Duration(seconds: 1));
      await shot(t, '60_tour_transfer_$lang');
      for (var k = 0; k < 3; k++) {
        await t.tapAt(const Offset(200, 120));
        await ft.settle(t, 600);
        await t.pump(const Duration(seconds: 1));
      }
      await ft.tap(t, find.byIcon(CupertinoIcons.back).first);
      await ft.settle(t, 600);
      await t.drag(find.byType(ListView).first, const Offset(0, 800));
      await ft.settle(t, 300);
      await ft.tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
      await ft.tap(t, find.text(names[1]));
      await ft.settle(t, 800);
      await t.tap(find.byIcon(CupertinoIcons.question_circle));
      await ft.settle(t, 600);
      await t.pump(const Duration(seconds: 1));
      await shot(t, '61_tour_settings_$lang');
      await ft.end(t);
    });
  }
  testWidgets('add tour', (t) async {
    await ft.boot(t, setup: (f) => f.prefs['theme'] = 'dark');
    await ft.tap(t, find.text('Add account'));
    await ft.settle(t, 800);
    await t.tap(find.byIcon(CupertinoIcons.question_circle));
    await ft.settle(t, 600);
    await t.pump(const Duration(seconds: 1));
    await shot(t, '62_tour_add_en');
    await ft.end(t);
  });
}
