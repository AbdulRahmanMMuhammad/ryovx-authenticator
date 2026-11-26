import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'flow_test.dart' as ft;

void main() {
  testWidgets(
    'onboarding stays on its dark backdrop when the system is light',
    (t) async {
      t.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
      await ft.boot(t, setup: (f) => f.prefs.remove('onboarded'));
      final title = find.text('Choose your language');
      expect(title, findsOneWidget);
      expect(Theme.of(t.element(title)).brightness, Brightness.dark);
      await ft.end(t);
    },
  );
}
