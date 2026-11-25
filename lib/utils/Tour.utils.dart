import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:showcase_tutorial/showcase_tutorial.dart';

import '../localization/l10n.dart';
import '../pages/Add.page.dart';
import '../pages/Settings.page.dart';
import '../pages/Transfer.page.dart';
import 'Glass.utils.dart';
import 'Vm.utils.dart';

class Tour {
  static final views = GlobalKey();
  static final plus = GlobalKey();
  static final tags = GlobalKey();
  static final search = GlobalKey();
  static final menu = GlobalKey();
  static final addScan = GlobalKey();
  static final addMode = GlobalKey();
  static final addFields = GlobalKey();
  static final trExport = GlobalKey();
  static final trImport = GlobalKey();
  static final stApp = GlobalKey();
  static final stSec = GlobalKey();
  static final stDanger = GlobalKey();

  static final card = GlobalKey();
  static Vm? _vm;
  static bool active = false;
  static int stage = 0;
  static final _started = <int>{};

  static List<GlobalKey> keysFor(int st) => switch (st) {
    0 => [search, card, views, tags, plus, menu],
    1 => [addScan, addMode, addFields],
    2 => [trExport, trImport],
    _ => [stApp, stSec, stDanger],
  };

  static const lastStage = 3;

  static Widget scope(int st, Widget Function(BuildContext) b) {
    final l = _vm?.l;
    return ShowCaseWidget(
      enableAutoScroll: true,
      showSkip: true,
      skipButtonText: l?.t('skip') ?? 'Skip',
      onFinish: _next,
      onDismiss: (_) => _end(),
      builder: Builder(
        builder: (c) {
          if (st > 0) _autostart(c, st);
          return b(c);
        },
      ),
    );
  }

  static void begin(Vm vm) {
    _vm = vm;
    active = true;
    stage = 0;
    _started.clear();
    vm.enterTourDemo();
  }

  static void startHome(BuildContext context) {
    if (!active || stage != 0 || !_started.add(0)) return;
    Future.delayed(const Duration(milliseconds: 450), () {
      if (active && context.mounted) {
        ShowCaseWidget.of(context).startShowCase(keysFor(0));
      }
    });
  }

  static void _autostart(BuildContext c, int st) {
    if (!active ||
        !(_vm?.tourDemo ?? false) ||
        stage != st ||
        !_started.add(st))
      return;
    Future.delayed(const Duration(milliseconds: 650), () {
      if (active && c.mounted) {
        ShowCaseWidget.of(c).startShowCase(keysFor(st));
      }
    });
  }

  static void _next() {
    final vm = _vm;
    if (!active || vm == null || !vm.tourDemo) return _end();
    if (stage >= lastStage) return _end();
    final nav = vm.navKey.currentState;
    if (nav == null) return _end();
    if (stage > 0) nav.pop();
    stage++;
    Future.delayed(const Duration(milliseconds: 250), () {
      final n = vm.navKey.currentState;
      if (!active || n == null) return;
      final Widget w = switch (stage) {
        1 => AddPage(vm: vm),
        2 => TransferPage(vm: vm),
        _ => SettingsPage(vm: vm),
      };
      n.push(
        MaterialPageRoute<void>(
          settings: RouteSettings(name: w.runtimeType.toString()),
          builder: (_) => w,
        ),
      );
    });
  }

  static void reset() {
    active = false;
    _started.clear();
  }

  static void _end() {
    final vm = _vm;
    if (!active) return;
    active = false;
    _started.clear();
    vm?.leaveTourDemo();
  }

  static Widget step(
    GlobalKey key,
    LPage lp,
    String id,
    Widget child, {
    ShapeBorder shape = const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(18)),
    ),
  }) {
    return Showcase(
      key: key,
      title: lp.t('${id}_t'),
      description: lp.t('${id}_d'),
      targetShapeBorder: shape,
      tooltipBackgroundColor: accent,
      textColor: Colors.white,
      titleTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
      descTextStyle: const TextStyle(color: Colors.white, fontSize: 15),
      child: child,
    );
  }
}
