import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:ryovx_auth/main.dart';
import 'package:ryovx_auth/pages/Lock.page.dart';
import 'package:ryovx_auth/utils/Account.utils.dart';
import 'package:ryovx_auth/utils/Tour.utils.dart';
import 'package:ryovx_auth/utils/Vm.utils.dart';

import 'flow_test.dart' as ft;

Future<void> frames(
  WidgetTester t,
  int ms, {
  int step = 16,
  bool gate = true,
}) async {
  for (var i = 0; i < ms; i += step) {
    await t.pump(Duration(milliseconds: step));
    if (gate) {
      expect(find.byType(Gate), findsNothing, reason: 'lock page at ${i}ms');
    }
    expect(find.text('Locked'), findsNothing, reason: 'Locked at ${i}ms');
  }
}

Future<ft.Fake> bootFrames(WidgetTester t, void Function(ft.Fake) setup) async {
  Tour.reset();
  final fake = ft.Fake();
  setup(fake);
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(ft.ch, fake.handle);
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  await t.pumpWidget(
    LiquidGlassWidgets.wrap(
      theme: const GlassThemeData.ios27(),
      brightnessResolver: Theme.maybeBrightnessOf,
      child: const RyovxApp(splash: false),
    ),
  );
  expect(find.byType(Gate), findsNothing);
  return fake;
}

void main() {
  testWidgets('no-lock cold start never builds a lock page', (t) async {
    await bootFrames(t, (f) => f.prefs['lock'] = 'none');
    await frames(t, 2500);
    expect(find.byType(AccountCard), findsWidgets);
    await ft.end(t);
  });

  testWidgets('no-lock background and resume never builds a lock page', (
    t,
  ) async {
    await bootFrames(t, (f) => f.prefs['lock'] = 'none');
    await frames(t, 1500);
    await ft.native('locked', null);
    await frames(t, 800);
    expect(find.byType(AccountCard), findsWidgets);
    await ft.end(t);
  });

  testWidgets('device lock still shows the lock page after a native lock', (
    t,
  ) async {
    await ft.boot(t);
    await ft.native('locked', null);
    await ft.settle(t, 900);
    expect(find.text('Locked'), findsOneWidget);
    await ft.end(t);
  });

  testWidgets('finishing onboarding without lock starts the tour at once', (
    t,
  ) async {
    final f = await ft.boot(
      t,
      setup: (f) {
        f.prefs.remove('onboarded');
        f.prefs['lock'] = 'none';
      },
    );
    for (var i = 0; i < 3; i++) {
      await ft.tap(t, find.text('Continue'));
    }
    await ft.readLegal(t, 'End User License Agreement', 'Privacy Policy');
    await ft.tap(t, find.text('I have read and agree').at(0));
    await ft.tap(t, find.text('I have read and agree').at(1));
    await ft.tap(t, find.text('Continue'));
    await ft.tap(t, find.text('No, start fresh'));
    expect(f.prefs['onboarded'], 'yes');
    expect(find.byType(Gate), findsNothing);
    await t.pump(const Duration(seconds: 2));
    expect(Tour.active, true);
    expect(find.byType(AccountCard), findsWidgets);
    await ft.tap(t, find.text('Skip'));
    expect(Tour.active, false);
    await ft.end(t);
  });

  testWidgets('a device lock during the tour resets the tour', (t) async {
    await ft.boot(t);
    await ft.tap(t, find.byIcon(CupertinoIcons.line_horizontal_3));
    await ft.tap(t, find.text('Guided tour'));
    await t.pump(const Duration(seconds: 2));
    expect(Tour.active, true);
    await ft.native('locked', null);
    await ft.settle(t, 900);
    expect(Tour.active, false);
    expect(find.text('Locked'), findsOneWidget);
    await ft.end(t);
  });

  testWidgets('no-lock unlock failure shows a retry page, never Locked', (
    t,
  ) async {
    final f = await bootFrames(t, (f) {
      f.prefs['lock'] = 'none';
      f.unlockOk = false;
      f.unlockErr = 'auth';
    });
    await frames(t, 1500, gate: false);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('The saved data could not be read.'), findsOneWidget);
    f.unlockOk = true;
    await t.tap(find.text('Retry'));
    await frames(t, 1500, gate: false);
    expect(find.byType(AccountCard), findsWidgets);
    expect(find.text('Retry'), findsNothing);
    await ft.end(t);
  });

  testWidgets('no-lock status exception shows a retry page', (t) async {
    final fake = ft.Fake()..prefs['lock'] = 'none';
    var fail = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ft.ch, (m) async {
          if (fail && m.method == 'status') throw PlatformException(code: 'x');
          return fake.handle(m);
        });
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    Tour.reset();
    await t.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.ios27(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: const RyovxApp(splash: false),
      ),
    );
    await frames(t, 1500, gate: false);
    expect(find.text('Retry'), findsOneWidget);
    fail = false;
    await t.tap(find.text('Retry'));
    await frames(t, 1500, gate: false);
    expect(find.byType(AccountCard), findsWidgets);
    await ft.end(t);
  });

  testWidgets('native lock arriving during a reopen triggers another reopen', (
    t,
  ) async {
    final fake = ft.Fake()..prefs['lock'] = 'none';
    Completer<void>? gate;
    var unlocks = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ft.ch, (m) async {
          if (m.method == 'unlock') {
            unlocks++;
            if (gate != null) await gate!.future;
          }
          return fake.handle(m);
        });
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    Tour.reset();
    await t.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.ios27(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: const RyovxApp(splash: false),
      ),
    );
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await frames(t, 1000);
    expect(unlocks, 1);
    gate = Completer<void>();
    await ft.native('locked', null);
    await frames(t, 200);
    await ft.native('locked', null);
    await frames(t, 200);
    gate.complete();
    gate = null;
    await frames(t, 1000);
    expect(unlocks >= 3, true, reason: '$unlocks');
    expect(find.byType(AccountCard), findsWidgets);
    await ft.end(t);
  });

  testWidgets('overlapping lock-mode changes are serialized', (t) async {
    final fake = ft.Fake();
    Completer<void>? gate = Completer<void>();
    var setLocks = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ft.ch, (m) async {
          if (m.method == 'setLock') {
            setLocks++;
            await gate!.future;
            return {'ok': false, 'err': 'canceled'};
          }
          return fake.handle(m);
        });
    final vm = Vm();
    final a = vm.setLock('none');
    final b = vm.setLock('none');
    final c = vm.changePw('x', 'y');
    expect(await b, '');
    expect(await c, '');
    gate.complete();
    gate = null;
    expect(await a, '');
    expect(setLocks, 1);
    expect(vm.lockBusy, false);
    vm.dispose();
  });

  testWidgets('erase and reset follow the mode the core reports', (t) async {
    for (final reported in ['none', 'device']) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ft.ch, (m) async {
            if (m.method == 'eraseAll' || m.method == 'resetVault') {
              return {'ok': true, 'mode': reported};
            }
            if (m.method == 'list') return [];
            if (m.method == 'codes') return [];
            return {'ok': true, 'svc': ''};
          });
      final vm = Vm()..lockMode = 'password';
      expect(await vm.eraseAll(), null);
      expect(vm.lockMode, reported);
      vm.lockMode = 'password';
      await vm.resetVault();
      expect(vm.lockMode, reported);
      vm.dispose();
    }
  });

  testWidgets('no-lock reopen failure after the session shows retry', (
    t,
  ) async {
    final f = await bootFrames(t, (f) => f.prefs['lock'] = 'none');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await frames(t, 1000);
    expect(find.byType(AccountCard), findsWidgets);
    f.unlockOk = false;
    f.unlockErr = 'auth';
    await ft.native('locked', null);
    await frames(t, 1000, gate: false);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Locked'), findsNothing);
    f.unlockOk = true;
    await t.tap(find.text('Retry'));
    await frames(t, 1000, gate: false);
    expect(find.text('Retry'), findsNothing);
    expect(find.byType(AccountCard), findsWidgets);
    await ft.end(t);
  });

  testWidgets('repeated native locks past the cap end in an explicit retry', (
    t,
  ) async {
    final fake = ft.Fake()..prefs['lock'] = 'none';
    var unlocks = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ft.ch, (m) async {
          if (m.method == 'unlock') {
            unlocks++;
            if (unlocks >= 2 && unlocks <= 4) {
              unawaited(ft.native('locked', null));
            }
          }
          return fake.handle(m);
        });
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    Tour.reset();
    await t.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.ios27(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: const RyovxApp(splash: false),
      ),
    );
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await frames(t, 1000);
    await ft.native('locked', null);
    await frames(t, 1500, gate: false);
    expect(find.text('Retry'), findsOneWidget);
    expect(unlocks, 4);
    await t.tap(find.text('Retry'));
    await frames(t, 1000, gate: false);
    expect(find.byType(AccountCard), findsWidgets);
    await ft.end(t);
  });
}
