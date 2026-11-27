import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ryovx_auth/utils/Splash.utils.dart';

import 'flow_test.dart' as ft;
import 'shots_test.dart' as st;

void main() {
  setUpAll(st.fonts);
  for (final s in const [1.0, 1.5, 2.0]) {
    final tag = (s * 10).round();
    testWidgets('legal and settings at text scale $s', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = s;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await ft.boot(
        t,
        setup: (f) {
          f.prefs.remove('onboarded');
          f.prefs['theme'] = 'dark';
        },
      );
      await ft.tap(t, find.text('Continue'));
      await ft.tap(t, find.text('Continue'));
      await ft.tap(t, find.text('Continue'));
      await st.shot(t, 'L${tag}_01_legal_cards');
      await t.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -900),
      );
      await st.shot(t, 'L${tag}_03_legal_scrolled');
      expect(find.text('Privacy Policy'), findsWidgets);
      await t.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, 900),
      );
      await ft.tap(t, find.text('End User License Agreement'));
      await st.shot(t, 'L${tag}_02_eula');
      await st.back(t);
      await ft.end(t);
    });
    testWidgets('home and settings at text scale $s', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = s;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await ft.boot(t, setup: (f) => f.prefs['theme'] = 'dark');
      await st.shot(t, 'L${tag}_10_home');
      await st.menuTo(t, 'Settings');
      await st.shot(t, 'L${tag}_11_settings');
      await t.drag(find.byType(ListView).last, const Offset(0, -2500));
      await ft.settle(t, 400);
      await st.shot(t, 'L${tag}_12_settings_bottom');
      await ft.end(t);
    });
  }

  testWidgets('system bar insets are respected', (t) async {
    await ft.boot(
      t,
      setup: (f) {
        f.prefs.remove('onboarded');
        f.prefs['theme'] = 'dark';
      },
    );
    t.view.padding = const FakeViewPadding(
      top: 132,
      bottom: 72,
      left: 48,
      right: 48,
    );
    t.view.viewPadding = const FakeViewPadding(
      top: 132,
      bottom: 72,
      left: 48,
      right: 48,
    );
    addTearDown(t.view.resetPadding);
    addTearDown(t.view.resetViewPadding);
    await ft.settle(t, 400);
    await st.shot(t, 'I_01_onboarding_lang');
    await ft.tap(t, find.text('Continue'));
    await ft.tap(t, find.text('Continue'));
    await ft.tap(t, find.text('Continue'));
    await st.shot(t, 'I_02_legal_cards');
    await ft.tap(t, find.text('End User License Agreement'));
    await st.shot(t, 'I_03_eula');
    await st.back(t);
    await ft.end(t);
  });
  testWidgets('home and settings respect insets', (t) async {
    await ft.boot(t, setup: (f) => f.prefs['theme'] = 'dark');
    t.view.padding = const FakeViewPadding(
      top: 132,
      bottom: 72,
      left: 48,
      right: 48,
    );
    t.view.viewPadding = const FakeViewPadding(
      top: 132,
      bottom: 72,
      left: 48,
      right: 48,
    );
    addTearDown(t.view.resetPadding);
    addTearDown(t.view.resetViewPadding);
    await ft.settle(t, 400);
    await st.shot(t, 'I_10_home');
    await st.menuTo(t, 'Settings');
    await st.shot(t, 'I_11_settings');
    await ft.end(t);
  });
  for (final dark in const [true, false]) {
    testWidgets('splash on the app backdrop dark=$dark', (t) async {
      final raw = (await t.runAsync(
        () => File('assets/splash/handwriting.json').readAsString(),
      ))!;
      final data = SplashData.parse(jsonDecode(raw) as Map<String, dynamic>);
      t.view.physicalSize = const Size(1080, 2340);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.resetPhysicalSize);
      await t.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: dark ? Brightness.dark : Brightness.light,
          ),
          home: RyovxSplash(data: data, animate: false, onDone: () {}),
        ),
      );
      await t.pump(const Duration(milliseconds: 100));
      if (st.goldensEnabled) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../shots/S_splash_${dark ? 'dark' : 'light'}.png'),
        );
      }
      await t.pump(const Duration(seconds: 2));
    });
  }
}

Object? tester(WidgetTester t) => t.takeException();
