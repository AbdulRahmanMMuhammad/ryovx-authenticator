import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ryovx_auth/utils/Splash.utils.dart';

import 'shots_test.dart' as st;

void main() {
  testWidgets('splash frames render from the stroke data', (t) async {
    final raw = (await t.runAsync(
      () => File('assets/splash/handwriting.json').readAsString(),
    ))!;
    final data = SplashData.parse(jsonDecode(raw) as Map<String, dynamic>);
    expect(data.motions.length, greaterThan(40));
    t.view.physicalSize = const Size(900, 520);
    t.view.devicePixelRatio = 1;
    final times = [0.1, 0.5, 1.2, 2.2, 2.7, 3.3, data.end];
    for (var i = 0; i < times.length; i++) {
      await t.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: ColoredBox(
            color: data.bg,
            child: SizedBox.expand(
              child: CustomPaint(painter: SplashPainter(data, times[i])),
            ),
          ),
        ),
      );
      if (st.goldensEnabled) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../shots/splash_$i.png'),
        );
      }
    }
  });

  testWidgets('splash shows the final frame and ends when animation is off', (
    t,
  ) async {
    final raw = (await t.runAsync(
      () => File('assets/splash/handwriting.json').readAsString(),
    ))!;
    final data = SplashData.parse(jsonDecode(raw) as Map<String, dynamic>);
    var done = 0;
    await t.pumpWidget(
      MaterialApp(
        home: RyovxSplash(data: data, animate: false, onDone: () => done++),
      ),
    );
    expect(done, 0);
    await t.pump(const Duration(milliseconds: 700));
    await t.pump(const Duration(milliseconds: 500));
    expect(done, 1);
  });

  testWidgets('splash animation runs for the JSON length then ends', (t) async {
    final raw = (await t.runAsync(
      () => File('assets/splash/handwriting.json').readAsString(),
    ))!;
    final data = SplashData.parse(jsonDecode(raw) as Map<String, dynamic>);
    var done = 0;
    await t.pumpWidget(
      MaterialApp(
        home: RyovxSplash(data: data, animate: true, onDone: () => done++),
      ),
    );
    await t.pump(const Duration(milliseconds: 4000));
    expect(done, 0);
    await t.pump(Duration(milliseconds: (data.end * 1000).round()));
    await t.pump(const Duration(milliseconds: 500));
    expect(done, 1);
  });
}
