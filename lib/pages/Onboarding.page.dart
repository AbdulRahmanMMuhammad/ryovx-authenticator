import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:onboarding_view/onboarding_view.dart';

import 'Base.page.dart';
import '../utils/Glass.utils.dart';
import '../utils/Legal.utils.dart';
import '../utils/Vm.utils.dart';

class Onboarding extends BaseStatefulPage {
  const Onboarding({super.key, required super.vm});

  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends BasePageState<Onboarding> {
  @override
  String get pageName => 'common';

  bool agreed = false;

  Vm get vm => widget.vm;

  Future<void> finish(bool transfer) async {
    vm.openTransfer = transfer;
    vm.tourOnboard = true;
    vm.statusKnown = false;
    await vm.setPref('consent', legalVersion);
    await vm.setPref('onboarded', 'yes');
    await vm.unlock();
  }

  final ctrl = OnboardingController();

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  Widget _dots(BuildContext context, OnboardingController c) =>
      ListenableBuilder(
        listenable: c,
        builder: (_, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < c.pageCount; i++)
              Semantics(
                button: true,
                selected: i == c.page,
                label: '${i + 1} / ${c.pageCount}',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => c.animateToPage(i),
                  child: SizedBox(
                    width: 36,
                    height: 48,
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: i == c.page ? 22 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == c.page
                              ? accent
                              : accent.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );

  Widget _forward(BuildContext context, OnboardingController c) {
    final l = vm.l;
    final last = c.isLast;
    if (last) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GButton(l.t('ob_yes'), () => finish(true)),
          const SizedBox(height: 8),
          GButton(l.t('ob_no'), () => finish(false), primary: false),
        ],
      );
    }
    final legal = c.index == 3;
    return GButton(
      l.t('cont'),
      legal && !agreed
          ? null
          : () async {
              if (legal) await vm.setPref('consent', legalVersion);
              await c.next();
            },
    );
  }

  Widget _legalBody(BuildContext context) {
    return StatefulBuilder(
      builder: (context, set) => Column(
        children: [
          LegalAccept(
            vm: vm,
            onChanged: (v) {
              set(() {});
              setState(() => agreed = v);
            },
          ),
        ],
      ),
    );
  }

  Widget _body(String title, String? sub, Widget child, {bool edge = false}) {
    return SafeArea(
      minimum: const EdgeInsets.symmetric(vertical: 8),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 8, bottom: 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            if (sub != null)
              Padding(
                padding: const EdgeInsets.only(top: 8, left: 16, right: 16),
                child: Text(
                  sub,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ),
            const SizedBox(height: 20),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: edge ? 12 : 16),
              child: child,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = vm.l;
    final dark = isDark(context);
    final base = OnboardingTheme.fromStyle(
      OnboardingStyle.liquidGlass,
      brightness: dark ? Brightness.dark : Brightness.light,
    );
    return OnboardingView(
      theme: base.copyWith(
        accentColor: accent,
        contentPadding: EdgeInsets.zero,
      ),
      style: OnboardingStyle.liquidGlass,
      controller: ctrl,
      showSkip: false,
      persistenceEnabled: false,
      onFinish: () {},
      indicatorBuilder: _dots,
      nextBuilder: _forward,
      finishBuilder: _forward,
      pages: [
        OnboardingPage(
          contentBuilder: (_) =>
              _body(l.t('ob_lang_title'), l.t('ob_lang_sub'), _langs()),
        ),
        OnboardingPage(
          contentBuilder: (_) =>
              _body(l.t('ob_theme_title'), l.t('ob_theme_sub'), _themes()),
        ),
        OnboardingPage(
          contentBuilder: (_) => _body(l.t('ob_feat_title'), null, _features()),
        ),
        OnboardingPage(
          contentBuilder: (c) => _body(
            l.t('ob_legal_title'),
            l.t('ob_legal_sub'),
            _legalBody(c),
            edge: true,
          ),
        ),
        OnboardingPage(
          contentBuilder: (_) => _body(
            l.t('ob_ga_title'),
            l.t('ob_ga_sub'),
            Icon(
              CupertinoIcons.arrow_right_arrow_left_circle_fill,
              size: 96,
              color: fgOf(context),
            ),
          ),
        ),
      ],
    );
  }

  Widget _option({
    required String label,
    String? sub,
    required bool on,
    required VoidCallback onTap,
    Widget? lead,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        selected: on,
        child: Press(
          onTap: onTap,
          child: Glass(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 16, 16),
            child: Row(
              children: [
                if (lead != null) ...[lead, const SizedBox(width: 14)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (sub != null)
                        Text(
                          sub,
                          style: TextStyle(
                            fontSize: 14,
                            color: Theme.of(context).hintColor,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(
                  on
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.circle,
                  color: on ? fgOf(context) : Theme.of(context).hintColor,
                  size: 26,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _langs() {
    const items = [
      ('en', 'English'),
      ('ar', 'العربية'),
      ('ja', '日本語'),
      ('zh', '中文'),
      ('ru', 'Русский'),
    ];
    final cur = vm.lang == 'system' ? vm.code : vm.lang;
    return Column(
      children: [
        for (final it in items)
          _option(
            label: it.$2,
            on: cur == it.$1,
            onTap: () => vm.setPref('lang', it.$1),
          ),
      ],
    );
  }

  Widget _themes() {
    final l = vm.l;
    Widget swatch(Color a, Color b) => Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          colors: [a, b],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [.5, .5],
        ),
        border: Border.all(color: Colors.grey.withValues(alpha: .5), width: .8),
      ),
    );
    return Column(
      children: [
        _option(
          label: l.t('th_light'),
          on: vm.theme == 'light',
          onTap: () => vm.setPref('theme', 'light'),
          lead: swatch(Colors.white, const Color(0xFFEAF2FF)),
        ),
        _option(
          label: l.t('th_dark'),
          on: vm.theme == 'dark',
          onTap: () => vm.setPref('theme', 'dark'),
          lead: swatch(Colors.black, const Color(0xFF0A0A0A)),
        ),
        _option(
          label: l.t('th_dyn'),
          sub: l.t('th_dyn_sub'),
          on: vm.theme == 'system',
          onTap: () => vm.setPref('theme', 'system'),
          lead: swatch(Colors.white, Colors.black),
        ),
      ],
    );
  }

  Widget _features() => featureList(context, vm);
}

Widget featureList(BuildContext context, Vm vm) {
  final l = vm.l;
  Widget row(IconData i, String t, String s) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Glass(
      child: Row(
        children: [
          Icon(i, color: fgOf(context), size: 34),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  s,
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  return Column(
    children: [
      row(CupertinoIcons.lock_shield_fill, l.t('f1'), l.t('f1s')),
      row(CupertinoIcons.qrcode_viewfinder, l.t('f2'), l.t('f2s')),
      row(CupertinoIcons.arrow_right_arrow_left, l.t('f3'), l.t('f3s')),
    ],
  );
}
