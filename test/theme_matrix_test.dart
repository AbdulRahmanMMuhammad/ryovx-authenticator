import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:ryovx_auth/utils/Glass.utils.dart';

import 'flow_test.dart' as ft;
import 'shots_test.dart' as st;

Future<Color> pixelAt(WidgetTester t, Finder f, Offset fraction) async {
  final box = t.renderObject<RenderBox>(f);
  final rect = box.localToGlobal(Offset.zero) & box.size;
  final p = Offset(
    rect.left + rect.width * fraction.dx,
    rect.top + rect.height * fraction.dy,
  );
  final boundary = t.renderObject(
    find.byType(RepaintBoundary).first,
  ) as RenderRepaintBoundary;
  final c = await t.runAsync(() async {
    final img = await boundary.toImage();
    final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    final w = img.width;
    final i = ((p.dy.round()) * w + p.dx.round()) * 4;
    return Color.fromARGB(
      data!.getUint8(i + 3),
      data.getUint8(i),
      data.getUint8(i + 1),
      data.getUint8(i + 2),
    );
  });
  return c!;
}

double contrastWithWhite(Color c) => 1.05 / (c.computeLuminance() + 0.05);

void main() {
  setUpAll(() async {
    await st.fonts();
    await LiquidGlassWidgets.initialize();
  });
  for (final lock in ['none', 'device', 'password']) {
    for (final th in ['system', 'light', 'dark']) {
      for (final plat in [Brightness.light, Brightness.dark]) {
        testWidgets(
          'theme $th on $plat with lock $lock keeps readable buttons',
          (t) async {
            t.platformDispatcher.platformBrightnessTestValue = plat;
            addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
            await ft.boot(
              t,
              setup: (f) {
                f.prefs['lock'] = lock;
                f.prefs['theme'] = th;
                f.prefs['backup'] = '${DateTime.now().millisecondsSinceEpoch}';
              },
            );
            if (lock == 'password') {
              await t.enterText(find.byType(EditableText), 'rightpassword');
              await ft.tap(t, find.text('Unlock'));
            }
            final expected = th == 'system'
                ? plat
                : (th == 'light' ? Brightness.light : Brightness.dark);
            final e = t.element(find.text('Add account'));
            expect(Theme.of(e).brightness, expected);
            expect(GlassTheme.brightnessOf(e), expected);
            await t.runAsync(
              () => Future.delayed(const Duration(milliseconds: 300)),
            );
            await t.pump();
            final fill = await pixelAt(
              t,
              find
                  .ancestor(
                    of: find.text('Add account'),
                    matching: find.byType(GButton),
                  )
                  .first,
              const Offset(.12, .5),
            );
            expect(
              contrastWithWhite(fill) >= 3.0,
              true,
              reason: '$lock $th $plat fill $fill',
            );
            await ft.end(t);
          },
        );
      }
    }
  }

  testWidgets('system brightness change follows at runtime', (t) async {
    t.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    await ft.boot(t, setup: (f) {
      f.prefs['lock'] = 'none';
      f.prefs['backup'] = '${DateTime.now().millisecondsSinceEpoch}';
    });
    var e = t.element(find.text('Add account'));
    expect(Theme.of(e).brightness, Brightness.light);
    t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await ft.settle(t, 600);
    e = t.element(find.text('Add account'));
    expect(Theme.of(e).brightness, Brightness.dark);
    expect(GlassTheme.brightnessOf(e), Brightness.dark);
    await ft.end(t);
  });
}
