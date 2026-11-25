import 'dart:async';

import 'package:animations/animations.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_physics/flutter_physics.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'page.dart';
import 'utils/Glass.utils.dart';
import 'utils/Splash.utils.dart';
import 'utils/Vm.utils.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LiquidGlassWidgets.initialize();
  runApp(
    LiquidGlassWidgets.wrap(
      theme: const GlassThemeData.ios27(),
      brightnessResolver: Theme.maybeBrightnessOf,
      child: const RyovxApp(),
    ),
  );
}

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
      builders: {
        TargetPlatform.android: SharedAxisPageTransitionsBuilder(
          transitionType: SharedAxisTransitionType.horizontal,
          fillColor: Colors.transparent,
        ),
      },
    ),
    textTheme: Typography.material2021().black.apply(
      fontFamilyFallback: const ['NotoSansArabic', 'NotoSansJP'],
      bodyColor: d ? Colors.white : const Color(0xFF111114),
      displayColor: d ? Colors.white : const Color(0xFF111114),
    ),
  );
}

class RyovxApp extends StatefulWidget {
  final bool splash;
  const RyovxApp({super.key, this.splash = true});

  @override
  State<RyovxApp> createState() => _RyovxAppState();
}

class _RyovxAppState extends State<RyovxApp> {
  final vm = Vm();
  late final AppLifecycleListener _life;
  SplashData? _splash;
  late bool _splashDone = !widget.splash;

  @override
  void initState() {
    super.initState();
    vm.init();
    if (widget.splash) {
      SplashData.load().then((d) {
        if (mounted) setState(() => _splash = d);
      });
    }
    vm.addListener(() {
      WidgetsBinding.instance.addPostFrameCallback((_) => syncLockOverlay(vm));
      WidgetsBinding.instance.scheduleFrame();
    });
    _life = AppLifecycleListener(
      onResume: () {
        if (vm.locked && vm.onboarded == 'yes' && !vm.pwMode) vm.unlock();
      },
    );
  }

  @override
  void dispose() {
    _life.dispose();
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => MaterialApp(
        navigatorKey: vm.navKey,
        navigatorObservers: [vm.tracker],
        debugShowCheckedModeBanner: false,
        title: 'Ryovx Authenticator',
        locale: vm.locale,
        supportedLocales: const [
          Locale('en'),
          Locale('ar'),
          Locale('ja'),
          Locale('zh'),
          Locale('ru'),
        ],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        themeMode: vm.themeMode,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        builder: (context, child) {
          final d = Theme.of(context).brightness == Brightness.dark;
          accentFg = d ? const Color(0xFF19E1E1) : accent;
          SystemChrome.setSystemUIOverlayStyle(
            SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
              statusBarIconBrightness: d ? Brightness.light : Brightness.dark,
              systemNavigationBarIconBrightness: d
                  ? Brightness.light
                  : Brightness.dark,
            ),
          );
          final mq = MediaQuery.of(context);
          return Material(
            type: MaterialType.transparency,
            child: Stack(
              children: [
                child!,
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 24 + mq.viewPadding.bottom,
                  child: _Toast(vm),
                ),
                if (!_splashDone)
                  Positioned.fill(
                    child: _splash == null || !vm.ready
                        ? const Backdrop(child: SizedBox.expand())
                        : RyovxSplash(
                            data: _splash!,
                            animate: vm.anim != 'off',
                            onDone: () {
                              if (mounted) setState(() => _splashDone = true);
                            },
                          ),
                  ),
              ],
            ),
          );
        },
        home: Root(vm),
      ),
    );
  }
}

class _Toast extends StatelessWidget {
  final Vm vm;
  const _Toast(this.vm);

  @override
  Widget build(BuildContext context) {
    final m = vm.message;
    return ASwitcher(
      duration: const Duration(milliseconds: 320),
      physics: Spring.withBounce(
        duration: const Duration(milliseconds: 320),
        bounce: 0.2,
      ),
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, .6),
            end: Offset.zero,
          ).animate(a),
          child: c,
        ),
      ),
      child: m == null
          ? const SizedBox.shrink()
          : Semantics(
              liveRegion: true,
              child: GestureDetector(
                key: ValueKey(m),
                onTap: () => vm.say(null),
                child: Material(
                  color: Colors.transparent,
                  child: Glass(
                    radius: 22,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            m,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Icon(
                          CupertinoIcons.xmark_circle_fill,
                          size: 20,
                          color: Theme.of(context).hintColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
