import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'glass.dart';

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
    colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: b),
    scaffoldBackgroundColor: Colors.transparent,
    splashFactory: NoSplash.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: CupertinoPageTransitionsBuilder()}),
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
    _life = AppLifecycleListener(onResume: () {
      if (vm.locked) vm.unlock();
    });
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
        supportedLocales: const [Locale('en'), Locale('ar'), Locale('ja')],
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
          SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            statusBarIconBrightness: d ? Brightness.light : Brightness.dark,
            systemNavigationBarIconBrightness: d ? Brightness.light : Brightness.dark,
          ));
          return Stack(children: [
            child!,
            Positioned(left: 16, right: 16, bottom: 24, child: _Toast(vm)),
          ]);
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
        child: SlideTransition(position: Tween(begin: const Offset(0, .6), end: Offset.zero).animate(a), child: c),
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
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    child: Row(children: [
                      Expanded(child: Text(m, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
                      Icon(CupertinoIcons.xmark_circle_fill, size: 20, color: Theme.of(context).hintColor),
                    ]),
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
    if (!vm.secure) {
      body = Gate(key: const ValueKey('nolock'), vm: vm, title: vm.l.t('nolock_title'), body: vm.l.t('nolock_body'), action: vm.l.t('retry'), onTap: vm.unlock);
    } else if (vm.locked) {
      body = Gate(key: const ValueKey('locked'), vm: vm, title: vm.l.t('lock_title'), body: vm.l.t('lock_body'), action: vm.l.t('unlock'), onTap: vm.unlock);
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
  const Gate({super.key, required this.vm, required this.title, required this.body, required this.action, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Backdrop(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: .6, end: 1),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.elasticOut,
                  builder: (_, v, c) => Transform.scale(scale: v, child: c),
                  child: const Glass(radius: 36, padding: EdgeInsets.all(26), child: Icon(CupertinoIcons.lock_shield_fill, size: 54, color: accent)),
                ),
                const SizedBox(height: 26),
                Text(vm.l.t('app'), style: const TextStyle(fontSize: 15, color: accent, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Semantics(header: true, child: Text(title, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700), textAlign: TextAlign.center)),
                const SizedBox(height: 10),
                Text(body, textAlign: TextAlign.center, style: TextStyle(fontSize: 17, color: Theme.of(context).hintColor)),
                const SizedBox(height: 30),
                SizedBox(width: double.infinity, child: GButton(action, onTap)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class Home extends StatelessWidget {
  final Vm vm;
  const Home({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    final l = vm.l;
    final children = <Widget>[];
    if (vm.vaultError) {
      children.add(Text(l.t('err_vault'), style: const TextStyle(color: Color(0xFFFF453A), fontSize: 16, fontWeight: FontWeight.w600)));
      children.add(const SizedBox(height: 12));
      children.add(GButton(l.t('retry'), vm.refresh, primary: false));
      children.add(const SizedBox(height: 12));
      if (!vm.confirmReset) {
        children.add(GButton(l.t('reset_vault'), () {
          vm.confirmReset = true;
          vm.ui();
        }, primary: false, danger: true));
      } else {
        children.add(Text(l.t('reset_body'), style: const TextStyle(fontSize: 15)));
        children.add(const SizedBox(height: 12));
        children.add(GButton(l.t('reset_go'), vm.resetVault, danger: true));
        children.add(const SizedBox(height: 10));
        children.add(GButton(l.t('cancel'), () {
          vm.confirmReset = false;
          vm.ui();
        }, primary: false));
      }
    } else if (vm.items.isEmpty) {
      children.add(const SizedBox(height: 70));
      children.add(Center(child: Icon(CupertinoIcons.shield_lefthalf_fill, size: 64, color: accent.withValues(alpha: .8))));
      children.add(const SizedBox(height: 16));
      children.add(Center(child: Text(l.t('empty_title'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700))));
      children.add(const SizedBox(height: 6));
      children.add(Center(child: Text(l.t('empty_body'), style: TextStyle(fontSize: 16, color: Theme.of(context).hintColor), textAlign: TextAlign.center)));
    } else {
      children.add(Padding(
        padding: const EdgeInsets.only(bottom: 10, left: 4),
        child: Text(l.t('tap_copy'), style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
      ));
      for (var i = 0; i < vm.items.length; i++) {
        final it = vm.items[i];
        children.add(Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _Entrance(index: i, child: AccountCard(vm: vm, item: it)),
        ));
      }
    }
    if (!vm.vaultError) {
      children.add(const SizedBox(height: 8));
      children.add(GButton(l.t('add'), () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => AddPage(vm: vm)))));
      children.add(const SizedBox(height: 60));
    }
    return GPage(
      title: l.t('accounts'),
      trailing: Semantics(
        button: true,
        label: l.t('settings'),
        child: Press(
          onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => SettingsPage(vm: vm))),
          child: const SizedBox(width: 48, height: 48, child: Icon(CupertinoIcons.gear_alt_fill, color: accent, size: 26)),
        ),
      ),
      children: children,
    );
  }
}

class _Entrance extends StatelessWidget {
  final int index;
  final Widget child;
  const _Entrance({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + (index.clamp(0, 6)) * 70),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 22 * (1 - v)), child: c)),
      child: child,
    );
  }
}

String _group(String c) {
  if (c.length == 6) return '${c.substring(0, 3)} ${c.substring(3)}';
  if (c.length == 8) return '${c.substring(0, 4)} ${c.substring(4)}';
  return c;
}

class AccountCard extends StatelessWidget {
  final Vm vm;
  final Item item;
  const AccountCard({super.key, required this.vm, required this.item});

  @override
  Widget build(BuildContext context) {
    final ci = vm.codes[item.id];
    final code = ci?.code ?? '';
    final hotp = item.type == 'hotp';
    final low = !hotp && (ci?.left ?? 99) <= 5;
    final spoken = code.split('').join(' ');
    final sub = item.subtitle;
    return Semantics(
      container: true,
      label: '${item.title}. $sub. $spoken',
      value: hotp ? null : '${ci?.left ?? 0} ${vm.l.t('seconds')}',
      onTapHint: vm.l.t('copied'),
      child: Press(
        onTap: code.isEmpty ? null : () => vm.copy(code),
        onLong: () => _sheet(context),
        child: Glass(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 8, 16),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ExcludeSemantics(child: Text(item.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis)),
                if (sub.isNotEmpty) ExcludeSemantics(child: Text(sub, style: TextStyle(fontSize: 14, color: Theme.of(context).hintColor), maxLines: 1, overflow: TextOverflow.ellipsis)),
                const SizedBox(height: 6),
                ExcludeSemantics(
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 320),
                      transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .25), end: Offset.zero).animate(a), child: c)),
                      child: Text(
                        _group(code),
                        key: ValueKey(code),
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          letterSpacing: 1.5,
                          color: low ? const Color(0xFFFF453A) : accent,
                        ),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
            if (hotp)
              Semantics(
                button: true,
                label: vm.l.t('next_code'),
                child: Press(onTap: () => vm.hotpNext(item.id), child: const SizedBox(width: 48, height: 48, child: Icon(CupertinoIcons.arrow_clockwise_circle_fill, color: accent, size: 34))),
              )
            else
              ExcludeSemantics(child: Ring(fraction: ci == null || ci.period == 0 ? 0 : ci.left / ci.period, low: low, child: Text('${ci?.left ?? 0}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: low ? const Color(0xFFFF453A) : null)))),
            Semantics(
              button: true,
              label: vm.l.t('menu'),
              child: Press(onTap: () => _sheet(context), child: SizedBox(width: 40, height: 48, child: Icon(CupertinoIcons.ellipsis, color: Theme.of(context).hintColor))),
            ),
          ]),
        ),
      ),
    );
  }

  void _sheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => DetailSheet(vm: vm, item: item),
    );
  }
}

class DetailSheet extends StatefulWidget {
  final Vm vm;
  final Item item;
  const DetailSheet({super.key, required this.vm, required this.item});

  @override
  State<DetailSheet> createState() => _DetailSheetState();
}

class _DetailSheetState extends State<DetailSheet> {
  String? secret;
  bool confirm = false;

  @override
  Widget build(BuildContext context) {
    final l = widget.vm.l;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, 14 + MediaQuery.of(context).viewInsets.bottom),
      child: Glass(
        radius: 34,
        padding: const EdgeInsets.all(22),
        child: Material(
          color: Colors.transparent,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(widget.item.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            if (widget.item.subtitle.isNotEmpty) Text(widget.item.subtitle, style: TextStyle(fontSize: 15, color: Theme.of(context).hintColor)),
            const SizedBox(height: 18),
            if (secret != null) ...[
              Directionality(textDirection: TextDirection.ltr, child: SelectableText(secret!, style: const TextStyle(fontSize: 18, fontFamily: 'monospace', fontWeight: FontWeight.w600))),
              const SizedBox(height: 16),
            ],
            if (secret == null) GButton(l.t('reveal'), () async {
              final r = await widget.vm.reveal(widget.item.id);
              if (r['ok'] == true && mounted) setState(() => secret = r['secret'] as String);
            }, primary: false),
            const SizedBox(height: 10),
            if (!confirm) GButton(l.t('delete'), () => setState(() => confirm = true), primary: false, danger: true)
            else ...[
              Text(l.t('delete_ask'), style: const TextStyle(fontSize: 15)),
              const SizedBox(height: 10),
              GButton(l.t('delete'), () async {
                await widget.vm.delete(widget.item.id);
                if (context.mounted) Navigator.of(context).pop();
              }, danger: true),
            ],
            const SizedBox(height: 10),
            GButton(l.t('close'), () => Navigator.of(context).pop(), primary: false),
          ]),
        ),
      ),
    );
  }
}

class AddPage extends StatefulWidget {
  final Vm vm;
  const AddPage({super.key, required this.vm});

  @override
  State<AddPage> createState() => _AddPageState();
}

class _AddPageState extends State<AddPage> {
  int mode = 0, typeI = 0, algoI = 0;
  final link = TextEditingController(), issuer = TextEditingController(), name = TextEditingController();
  final secret = TextEditingController(), digits = TextEditingController(text: '6'), period = TextEditingController(text: '30');
  String? err;
  bool busy = false;
  static const types = ['totp', 'hotp', 'steam'];
  static const algos = ['SHA1', 'SHA256', 'SHA512'];

  @override
  void dispose() {
    link.dispose();
    secret.dispose();
    super.dispose();
  }

  Future<void> save() async {
    setState(() => busy = true);
    final r = mode == 0
        ? await widget.vm.addLink(link.text)
        : await widget.vm.addManual({
            'issuer': issuer.text,
            'name': name.text,
            'secret': secret.text,
            'type': types[typeI],
            'algo': algos[algoI],
            'digits': int.tryParse(digits.text) ?? 0,
            'period': int.tryParse(period.text) ?? 0,
          });
    if (!mounted) return;
    setState(() {
      busy = false;
      err = r;
    });
    if (r == null) {
      link.clear();
      secret.clear();
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.vm.l;
    return GPage(
      title: l.t('add'),
      backLabel: l.t('back'),
      children: [
        Seg(labels: [l.t('link'), l.t('manual')], index: mode, onChanged: (i) => setState(() => mode = i)),
        const SizedBox(height: 16),
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: mode == 0
              ? Column(children: [GField(l.t('otp_link'), link, sensitive: true, lines: 3)])
              : Column(children: [
                  GField(l.t('issuer'), issuer),
                  const SizedBox(height: 12),
                  GField(l.t('name'), name),
                  const SizedBox(height: 12),
                  GField(l.t('secret'), secret, sensitive: true),
                  const SizedBox(height: 16),
                  Align(alignment: AlignmentDirectional.centerStart, child: Text(l.t('type'), style: TextStyle(color: Theme.of(context).hintColor))),
                  const SizedBox(height: 6),
                  Seg(labels: const ['TOTP', 'HOTP', 'Steam'], index: typeI, onChanged: (i) => setState(() {
                    typeI = i;
                    if (i == 2) {
                      digits.text = '5';
                      period.text = '30';
                      algoI = 0;
                    } else if (digits.text == '5') {
                      digits.text = '6';
                    }
                  })),
                  if (typeI != 2) ...[
                    const SizedBox(height: 14),
                    Align(alignment: AlignmentDirectional.centerStart, child: Text(l.t('algo'), style: TextStyle(color: Theme.of(context).hintColor))),
                    const SizedBox(height: 6),
                    Seg(labels: const ['SHA-1', 'SHA-256', 'SHA-512'], index: algoI, onChanged: (i) => setState(() => algoI = i)),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: GField(l.t('digits'), digits, keyboard: TextInputType.number)),
                      const SizedBox(width: 12),
                      if (typeI == 0) Expanded(child: GField(l.t('period'), period, keyboard: TextInputType.number)),
                    ]),
                  ],
                ]),
        ),
        if (err != null)
          Padding(padding: const EdgeInsets.only(top: 12), child: Semantics(liveRegion: true, child: Text(err!, style: const TextStyle(color: Color(0xFFFF453A), fontSize: 15)))),
        const SizedBox(height: 20),
        GButton(l.t('save'), busy ? null : save),
      ],
    );
  }
}

class SettingsPage extends StatelessWidget {
  final Vm vm;
  const SettingsPage({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final l = vm.l;
        const themes = ['system', 'light', 'dark'];
        const langs = ['system', 'en', 'ar', 'ja'];
        void go(Widget w) => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => w));
        if (vm.importReady) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted && vm.importReady && ModalRoute.of(context)?.isCurrent == true) go(ImportPage(vm: vm));
          });
        }
        return GPage(
          title: l.t('settings'),
          backLabel: l.t('back'),
          children: [
            Glass(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.t('theme'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Seg(labels: [l.t('system'), l.t('light'), l.t('dark')], index: themes.indexOf(vm.theme), onChanged: (i) => vm.setPref('theme', themes[i])),
                const SizedBox(height: 18),
                Text(l.t('language'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Seg(labels: [l.t('system'), 'English', 'العربية', '日本語'], index: langs.indexOf(vm.lang), onChanged: (i) => vm.setPref('lang', langs[i])),
              ]),
            ),
            const SizedBox(height: 14),
            if (!vm.vaultError) ...[
              GButton(l.t('migrate'), () => go(MigratePage(vm: vm)), primary: false),
              const SizedBox(height: 10),
              GButton(l.t('export'), vm.items.isEmpty ? null : () => go(ExportPage(vm: vm)), primary: false),
              const SizedBox(height: 10),
              GButton(l.t('import'), vm.pickImport, primary: false),
              const SizedBox(height: 14),
            ],
            Glass(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.t('about'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(l.t('about_body'), style: TextStyle(fontSize: 14, color: Theme.of(context).hintColor)),
                const SizedBox(height: 8),
                Directionality(textDirection: TextDirection.ltr, child: Text('0.2.0-test (3)', style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor))),
              ]),
            ),
          ],
        );
      },
    );
  }
}

class ExportPage extends StatefulWidget {
  final Vm vm;
  const ExportPage({super.key, required this.vm});

  @override
  State<ExportPage> createState() => _ExportPageState();
}

class _ExportPageState extends State<ExportPage> {
  final p1 = TextEditingController(), p2 = TextEditingController();
  String? err;
  bool busy = false;

  @override
  void dispose() {
    p1.dispose();
    p2.dispose();
    super.dispose();
  }

  Future<void> go() async {
    final l = widget.vm.l;
    if (p1.text.length < 10) return setState(() => err = l.t('pw_short'));
    if (p1.text != p2.text) return setState(() => err = l.t('pw_match'));
    setState(() {
      err = null;
      busy = true;
    });
    final r = await widget.vm.export(p1.text);
    if (!mounted) return;
    p1.clear();
    p2.clear();
    setState(() {
      busy = false;
      err = r;
    });
    if (r == null) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.vm.l;
    return GPage(
      title: l.t('export'),
      backLabel: l.t('back'),
      children: [
        Text(l.t('export_note'), style: TextStyle(fontSize: 15, color: Theme.of(context).hintColor)),
        const SizedBox(height: 16),
        GField(l.t('backup_pw'), p1, sensitive: true),
        const SizedBox(height: 12),
        GField(l.t('backup_pw2'), p2, sensitive: true),
        if (err != null) Padding(padding: const EdgeInsets.only(top: 12), child: Semantics(liveRegion: true, child: Text(err!, style: const TextStyle(color: Color(0xFFFF453A))))),
        const SizedBox(height: 20),
        GButton(l.t('export_save'), busy ? null : go),
      ],
    );
  }
}

class ImportPage extends StatefulWidget {
  final Vm vm;
  const ImportPage({super.key, required this.vm});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  final pw = TextEditingController();
  String? err;
  bool busy = false;

  @override
  void dispose() {
    pw.dispose();
    super.dispose();
  }

  Future<void> go() async {
    setState(() => busy = true);
    final r = await widget.vm.importGo(pw.text);
    if (!mounted) return;
    pw.clear();
    setState(() {
      busy = false;
      err = r;
    });
    if (r == null) Navigator.of(context).popUntil((x) => x.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.vm.l;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) widget.vm.cancelImport();
      },
      child: GPage(
        title: l.t('import'),
        backLabel: l.t('back'),
        children: [
          Text(l.t('import_enter'), style: TextStyle(fontSize: 15, color: Theme.of(context).hintColor)),
          const SizedBox(height: 16),
          GField(l.t('backup_pw'), pw, sensitive: true),
          if (err != null) Padding(padding: const EdgeInsets.only(top: 12), child: Semantics(liveRegion: true, child: Text(err!, style: const TextStyle(color: Color(0xFFFF453A))))),
          const SizedBox(height: 20),
          GButton(l.t('import_go'), busy ? null : go),
        ],
      ),
    );
  }
}

class MigratePage extends StatefulWidget {
  final Vm vm;
  const MigratePage({super.key, required this.vm});

  @override
  State<MigratePage> createState() => _MigratePageState();
}

class _MigratePageState extends State<MigratePage> {
  final link = TextEditingController();
  String? err;
  bool busy = false;

  @override
  void dispose() {
    link.dispose();
    super.dispose();
  }

  Future<void> go() async {
    setState(() => busy = true);
    final r = await widget.vm.migrate(link.text);
    if (!mounted) return;
    link.clear();
    setState(() {
      busy = false;
      err = r;
    });
    if (r == null) Navigator.of(context).popUntil((x) => x.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.vm.l;
    return GPage(
      title: l.t('migrate'),
      backLabel: l.t('back'),
      children: [
        Text(l.t('migrate_body'), style: TextStyle(fontSize: 15, color: Theme.of(context).hintColor)),
        const SizedBox(height: 8),
        Text(l.t('qr_note'), style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
        const SizedBox(height: 16),
        GField(l.t('migrate_hint'), link, sensitive: true, lines: 4),
        if (err != null) Padding(padding: const EdgeInsets.only(top: 12), child: Semantics(liveRegion: true, child: Text(err!, style: const TextStyle(color: Color(0xFFFF453A))))),
        const SizedBox(height: 20),
        GButton(l.t('migrate_go'), busy ? null : go),
      ],
    );
  }
}
