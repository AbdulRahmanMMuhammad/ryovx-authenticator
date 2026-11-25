import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'glass.dart';
import 'home.dart';
import 'legal.dart';
import 'onboarding.dart';
import 'vm.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RyovxApp());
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
      builders: {TargetPlatform.android: CupertinoPageTransitionsBuilder()},
    ),
    textTheme: Typography.material2021().black.apply(
      fontFamilyFallback: const ['NotoSansArabic', 'NotoSansJP'],
      bodyColor: d ? Colors.white : const Color(0xFF111114),
      displayColor: d ? Colors.white : const Color(0xFF111114),
    ),
  );
}

class RyovxApp extends StatefulWidget {
  const RyovxApp({super.key});

  @override
  State<RyovxApp> createState() => _RyovxAppState();
}

class _RyovxAppState extends State<RyovxApp> {
  final vm = Vm();
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    vm.init();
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
          return Stack(
            children: [
              child!,
              Positioned(left: 16, right: 16, bottom: 24, child: _Toast(vm)),
            ],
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
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: Curves.easeOutBack,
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

class Root extends StatelessWidget {
  final Vm vm;
  const Root(this.vm, {super.key});

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (!vm.ready) {
      body = const Backdrop(key: ValueKey('boot'), child: SizedBox.expand());
    } else if (vm.onboarded != 'yes') {
      body = Onboarding(key: const ValueKey('onboarding'), vm: vm);
    } else if (vm.consent != legalVersion) {
      body = ConsentGate(key: const ValueKey('consent'), vm: vm);
    } else if (!vm.secure) {
      body = Gate(
        key: const ValueKey('nolock'),
        vm: vm,
        title: vm.l.t('nolock_title'),
        body: vm.l.t('nolock_body'),
        action: vm.l.t('retry'),
        onTap: vm.unlock,
        extra: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GButton(vm.l.t('nolock_go'), vm.chooseNone, primary: false),
            const SizedBox(height: 10),
            EraseButton(vm: vm),
          ],
        ),
      );
    } else if (vm.locked) {
      body = vm.pwMode
          ? PwGate(key: const ValueKey('pwlock'), vm: vm)
          : Gate(
              key: const ValueKey('locked'),
              vm: vm,
              title: vm.l.t('lock_title'),
              body: vm.l.t('lock_body'),
              action: vm.l.t('unlock'),
              onTap: vm.unlock,
            );
    } else {
      body = Home(key: const ValueKey('home'), vm: vm);
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      switchInCurve: Curves.easeOutCubic,
      child: body,
    );
  }
}

class Gate extends StatelessWidget {
  final Vm vm;
  final String title, body, action;
  final VoidCallback onTap;
  final Widget? extra;
  const Gate({
    super.key,
    required this.vm,
    required this.title,
    required this.body,
    required this.action,
    required this.onTap,
    this.extra,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Backdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: .6, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.elasticOut,
                    builder: (_, v, c) => Transform.scale(scale: v, child: c),
                    child: Glass(
                      radius: 36,
                      padding: EdgeInsets.all(26),
                      child: Icon(
                        CupertinoIcons.lock_shield_fill,
                        size: 54,
                        color: accentFg,
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Text(
                    vm.l.t('app'),
                    style: TextStyle(
                      fontSize: 15,
                      color: accentFg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    body,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                  if (extra != null) ...[const SizedBox(height: 20), extra!],
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    child: GButton(action, onTap),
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

class PwGate extends StatefulWidget {
  final Vm vm;
  const PwGate({super.key, required this.vm});

  @override
  State<PwGate> createState() => _PwGateState();
}

class _PwGateState extends State<PwGate> {
  final pw = TextEditingController();
  String? err;

  @override
  void dispose() {
    pw.dispose();
    super.dispose();
  }

  Future<void> go() async {
    final e = await widget.vm.unlockPw(pw.text);
    if (!mounted) return;
    pw.clear();
    setState(() => err = e);
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.vm.l;
    return Gate(
      vm: widget.vm,
      title: l.t('lock_title'),
      body: l.t('lock_pw_body'),
      action: l.t('unlock_pw'),
      onTap: go,
      extra: Column(
        children: [
          GField(l.t('pw_enter'), pw, sensitive: true),
          if (err != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  err!,
                  style: const TextStyle(
                    color: Color(0xFFFF453A),
                    fontSize: 15,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class EraseButton extends StatelessWidget {
  final Vm vm;
  const EraseButton({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    final l = vm.l;
    return GButton(l.t('reset_vault'), () async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l.t('reset_vault')),
          content: Text(l.t('reset_body')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l.t('cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(
                l.t('reset_go'),
                style: const TextStyle(color: Color(0xFFFF453A)),
              ),
            ),
          ],
        ),
      );
      if (ok == true) await vm.resetVault();
    }, danger: true);
  }
}
