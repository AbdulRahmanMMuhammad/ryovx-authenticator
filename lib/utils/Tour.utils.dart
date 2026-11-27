import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:showcase_tutorial/showcase_tutorial.dart';

import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../localization/l10n.dart';
import '../pages/About.page.dart';
import '../pages/Add.page.dart';
import '../pages/Migrate.page.dart';
import '../pages/PlainImport.page.dart';
import '../pages/Reorder.page.dart';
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
  static final stA11y = GlobalKey();

  static final aboutCard = GlobalKey();
  static final reorderList = GlobalKey();
  static final migrateField = GlobalKey();
  static final plainImport = GlobalKey();
  static final card = GlobalKey();
  static const last = 7;
  static Vm? _vm;
  static bool active = false;
  static int stage = 0;
  static final _started = <int>{};

  static List<GlobalKey> keysFor() => [search, card, views, tags, plus, menu];

  static Widget scope(int st, Widget Function(BuildContext) b, {Vm? vm}) {
    final l = (vm ?? _vm)?.l;
    return ShowCaseWidget(
      enableAutoScroll: true,
      showSkip: true,
      skipButtonText: l?.t('skip') ?? 'Skip',
      onFinish: _next,
      onDismiss: (_) => _end(),
      builder: Builder(
        builder: (c) {
          if (st > 0) startPage(c, st);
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
        ShowCaseWidget.of(context).startShowCase(keysFor());
      }
    });
  }

  static List<GlobalKey> _keys(int n) => switch (n) {
    0 => keysFor(),
    1 => [addScan, addMode, addFields],
    2 => [trExport, trImport],
    3 => [stApp, stSec, stA11y, stDanger],
    4 => [aboutCard],
    5 => [reorderList],
    6 => [migrateField],
    _ => [plainImport],
  };

  static Widget _page(int n, Vm vm) => switch (n) {
    1 => AddPage(vm: vm),
    2 => TransferPage(vm: vm),
    3 => SettingsPage(vm: vm),
    4 => AboutPage(vm: vm),
    5 => ReorderPage(vm: vm),
    6 => MigratePage(vm: vm),
    _ => PlainImportPage(vm: vm),
  };

  static void startPage(BuildContext context, int n) {
    if (!active || stage != n || !_started.add(n)) return;
    Future.delayed(const Duration(milliseconds: 500), () {
      if (active && stage == n && context.mounted) {
        ShowCaseWidget.of(context).startShowCase(_keys(n));
      }
    });
  }

  static void _next() {
    final vm = _vm;
    if (!active || vm == null) return;
    final nav = vm.navKey.currentState;
    if (nav == null) return _end();
    if (stage > 0) nav.pop();
    stage++;
    if (stage > last) return _end();
    final n = stage;
    Future.delayed(const Duration(milliseconds: 400), () {
      final st = vm.navKey.currentState;
      if (!active || stage != n || st == null) return;
      st.push(
        MaterialPageRoute<void>(
          settings: RouteSettings(name: 'Tour$n'),
          builder: (_) => _page(n, vm),
        ),
      );
    });
  }

  static Widget help(BuildContext tc, Vm vm, List<GlobalKey> keys) =>
      GlassIconButton(
        icon: Icon(CupertinoIcons.question_circle, color: accentFg),
        semanticLabel: vm.l.page('tour').t('tour_page'),
        onPressed: () => ShowCaseWidget.of(tc).startShowCase(keys),
      );

  static void reset() {
    active = false;
    _started.clear();
  }

  static void _end() {
    final vm = _vm;
    if (!active) return;
    active = false;
    _started.clear();
    vm?.navKey.currentState?.popUntil((r) => r.isFirst);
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
