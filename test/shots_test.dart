import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:showcase_tutorial/showcase_tutorial.dart';

import 'flow_test.dart' as ft;

Future<ByteData> f(String p) async =>
    ByteData.view((await File(p).readAsBytes()).buffer);

/// Golden comparisons only run when RYOVX_GOLDENS=1: the shots/ baselines are
/// not committed, so a bare `flutter test` has nothing to compare against.
/// Refresh them with `RYOVX_GOLDENS=1 flutter test --update-goldens`.
final bool goldensEnabled = Platform.environment['RYOVX_GOLDENS'] == '1';

/// Flutter keeps its bundled fonts in the SDK cache, which is not always at
/// $HOME/flutter (CI installs it elsewhere), so probe the usual roots.
String? sdkFontsDir() {
  final home = Platform.environment['HOME'];
  final roots = <String>[
    if (Platform.environment['FLUTTER_ROOT'] case final r?) r,
    if (home != null) '$home/flutter',
    // <flutter>/bin/cache/dart-sdk/bin/dart -> <flutter>/bin/cache
    File(Platform.resolvedExecutable).parent.parent.parent.path,
  ];
  for (final root in roots) {
    final dir = Directory('$root/bin/cache/artifacts/material_fonts');
    if (dir.existsSync()) return dir.path;
  }
  return null;
}

/// Loads whichever of [paths] exist; a missing font is skipped instead of
/// failing every test in the file.
Future<void> loadFont(String family, List<String> paths) async {
  final present = paths.where((p) => File(p).existsSync()).toList();
  if (present.isEmpty) return;
  final loader = FontLoader(family);
  for (final p in present) {
    loader.addFont(f(p));
  }
  await loader.load();
}

Future<void> fonts() async {
  final home = Platform.environment['HOME'];
  final base = sdkFontsDir();
  if (base != null) {
    await loadFont('Roboto', [
      '$base/Roboto-Regular.ttf',
      '$base/Roboto-Medium.ttf',
      '$base/Roboto-Bold.ttf',
    ]);
    await loadFont('MaterialIcons', ['$base/MaterialIcons-Regular.otf']);
  }
  await loadFont('NotoSansArabic', [
    '/usr/share/fonts/truetype/noto/NotoKufiArabic-Regular.ttf',
    '/usr/share/fonts/truetype/noto/NotoKufiArabic-Bold.ttf',
  ]);
  await loadFont('NotoSansJP', [
    '/usr/share/fonts/truetype/droid/DroidSansFallbackFull.ttf',
  ]);
  if (home != null) {
    final pubDev = Directory('$home/.pub-cache/hosted/pub.dev');
    final icons = pubDev.existsSync()
        ? pubDev
              .listSync()
              .whereType<Directory>()
              .map((d) => d.path)
              .where((p) => p.split('/').last.startsWith('cupertino_icons-'))
              .map((p) => '$p/assets/CupertinoIcons.ttf')
              .toList()
        : <String>[];
    await loadFont('packages/cupertino_icons/CupertinoIcons', icons);
  }
}

Future<void> shot(WidgetTester t, String n) async {
  await ft.settle(t, 900);
  await t.runAsync(() => Future.delayed(const Duration(milliseconds: 400)));
  await t.pump();
  if (!goldensEnabled) return;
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
  testWidgets('onboarding and legal', (t) async {
    await ft.boot(
      t,
      setup: (f) {
        f.prefs.remove('onboarded');
        f.prefs['theme'] = 'dark';
      },
    );
    await shot(t, '01_onboarding_language');
    await ft.tap(t, find.text('Continue'));
    await ft.tap(t, find.text('Continue'));
    await ft.tap(t, find.text('Continue'));
    await shot(t, '02_legal_cards_unread');
    await ft.tap(t, find.text('End User License Agreement'));
    await shot(t, '03_eula_top');
    for (var i = 0; i < 12; i++) {
      await t.drag(find.byType(ListView).last, const Offset(0, -2000));
      await ft.settle(t, 200);
    }
    await shot(t, '04_eula_bottom');
    await back(t);
    await shot(t, '05_legal_eula_read');
    await ft.end(t);
  });
  testWidgets('home, tour and settings', (t) async {
    await ft.boot(t, setup: (f) => f.prefs['theme'] = 'dark');
    await shot(t, '10_home');
    await ft.tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
    await ft.tap(t, find.text('Guided tour'));
    await t.pump(const Duration(seconds: 2));
    var n = 0;
    for (var i = 0; i < 40; i++) {
      final sc = find.byType(Showcase);
      if (sc.evaluate().isEmpty) {
        await ft.settle(t, 600);
        await t.pump(const Duration(seconds: 1));
        if (find.byType(Showcase).evaluate().isEmpty) break;
        continue;
      }
      n++;
      ShowCaseWidget.of(t.element(sc.first)).next();
      await ft.settle(t, 600);
      await t.pump(const Duration(seconds: 1));
    }
    expect(n, greaterThan(10));
    await ft.end(t);
  });
  testWidgets('settings page', (t) async {
    await ft.boot(t, setup: (f) => f.prefs['theme'] = 'dark');
    await menuTo(t, 'Settings');
    await shot(t, '30_settings_top');
    await t.drag(find.byType(ListView).last, const Offset(0, -2500));
    await ft.settle(t, 400);
    await shot(t, '31_settings_danger');
    await ft.end(t);
  });
  for (final l in const [
    ('ar', 'الإعدادات'),
    ('ja', '設定'),
    ('zh', '设置'),
    ('ru', 'Настройки'),
  ]) {
    testWidgets('settings in ${l.$1}', (t) async {
      await ft.boot(
        t,
        setup: (f) {
          f.prefs['theme'] = 'dark';
          f.prefs['lang'] = l.$1;
        },
      );
      await menuTo(t, l.$2);
      await shot(t, '32_settings_${l.$1}');
      await ft.end(t);
    });
  }
  testWidgets('lock screen', (t) async {
    await ft.boot(t, setup: (f) => f.prefs['theme'] = 'dark');
    await ft.native('locked', null);
    await ft.settle(t, 600);
    await shot(t, '40_lock');
    await ft.end(t);
  });
}
