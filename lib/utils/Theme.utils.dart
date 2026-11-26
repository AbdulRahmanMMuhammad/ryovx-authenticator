import 'package:flutter/material.dart';

import 'Glass.utils.dart';

final lightTheme = _theme(Brightness.light);
final darkTheme = _theme(Brightness.dark);

ThemeData _theme(Brightness b) {
  final d = b == Brightness.dark;
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: ColorScheme.fromSeed(
      seedColor: accent,
      brightness: b,
      surface: d ? Colors.black : null,
    ),
    scaffoldBackgroundColor: Colors.transparent,
    splashFactory: NoSplash.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeUpwardsPageTransitionsBuilder()},
    ),
    textTheme: Typography.material2021().black.apply(
      fontFamilyFallback: const ['NotoSansArabic', 'NotoSansJP'],
      bodyColor: d ? Colors.white : const Color(0xFF111114),
      displayColor: d ? Colors.white : const Color(0xFF111114),
    ),
  );
}
