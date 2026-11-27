import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:showcase_tutorial/showcase_tutorial.dart';

import 'flow_test.dart' as ft;
import 'shots_test.dart' as st;

void main() {
  setUpAll(() async {
    await st.fonts();
    await LiquidGlassWidgets.initialize();
  });
  testWidgets('retry page after a failed no-lock reopen', (t) async {
    final f = await ft.boot(t, setup: (f) => f.prefs['lock'] = 'none');
    await st.shot(t, 'R2_01_nolock_home');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    f.unlockOk = false;
    f.unlockErr = 'auth';
    await ft.native('locked', null);
    await ft.settle(t, 600);
    await st.shot(t, 'R2_02_retry_page');
    await ft.end(t);
  });
  testWidgets('guided tour starts after onboarding', (t) async {
    await ft.boot(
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
    await t.pump(const Duration(seconds: 2));
    expect(find.byType(Showcase), findsWidgets);
    await ft.end(t);
  });
}
