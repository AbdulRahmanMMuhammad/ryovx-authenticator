import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'glass.dart';
import 'legal.dart';
import 'vm.dart';

class Onboarding extends StatefulWidget {
  final Vm vm;
  const Onboarding({super.key, required this.vm});

  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  int step = 0;
  bool agreed = false;

  Vm get vm => widget.vm;

  Future<void> finish(bool transfer) async {
    vm.openTransfer = transfer;
    await vm.setPref('onboarded', 'yes');
    await vm.unlock();
  }

  void next() => setState(() => step++);

  @override
  Widget build(BuildContext context) {
    final l = vm.l;
    final Widget page;
    switch (step) {
      case 0:
        page = _Step(
          key: const ValueKey(0),
          title: l.t('ob_lang_title'),
          sub: l.t('ob_lang_sub'),
          action: l.t('cont'),
          onAction: next,
          child: _langs(),
        );
      case 1:
        page = _Step(
          key: const ValueKey(1),
          title: l.t('ob_theme_title'),
          sub: l.t('ob_theme_sub'),
          action: l.t('cont'),
          onAction: next,
          child: _themes(),
        );
      case 2:
        page = _Step(
          key: const ValueKey(2),
          title: l.t('ob_feat_title'),
          action: l.t('cont'),
          onAction: next,
          child: _features(),
        );
      case 3:
        page = _Step(
          key: const ValueKey(3),
          title: l.t('ob_legal_title'),
          sub: l.t('ob_legal_sub'),
          action: l.t('cont'),
          onAction: agreed
              ? () async {
                  await vm.setPref('consent', legalVersion);
                  next();
                }
              : null,
          child: Column(
            children: [
              SizedBox(
                height: 360,
                child: Glass(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: legalBody(context, vm),
                    ),
                  ),
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: agreed,
                activeColor: accent,
                title: Text(l.t('ob_agree')),
                onChanged: (v) => setState(() => agreed = v == true),
              ),
            ],
          ),
        );
      default:
        page = _Step(
          key: const ValueKey(4),
          title: l.t('ob_ga_title'),
          sub: l.t('ob_ga_sub'),
          action: l.t('ob_yes'),
          onAction: () => finish(true),
          second: l.t('ob_no'),
          onSecond: () => finish(false),
          child: Center(
            child: Icon(
              CupertinoIcons.arrow_right_arrow_left_circle_fill,
              size: 96,
              color: accentFg,
            ),
          ),
        );
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Backdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 5; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == step ? 22 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: i == step
                              ? accent
                              : Theme.of(context).hintColor
                                    .withValues(alpha: .35),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 340),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (c, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(.06, 0),
                        end: Offset.zero,
                      ).animate(a),
                      child: c,
                    ),
                  ),
                  child: page,
                ),
              ),
            ],
          ),
        ),
      ),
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
                  color: on ? accentFg : Theme.of(context).hintColor,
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

class _Step extends StatelessWidget {
  final String title, action;
  final String? sub, second;
  final VoidCallback? onAction;
  final VoidCallback? onSecond;
  final Widget child;
  const _Step({
    super.key,
    required this.title,
    this.sub,
    required this.action,
    required this.onAction,
    this.second,
    this.onSecond,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                letterSpacing: -.5,
              ),
            ),
          ),
          if (sub != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                sub!,
                style: TextStyle(
                  fontSize: 16,
                  color: Theme.of(context).hintColor,
                ),
              ),
            ),
          const SizedBox(height: 26),
          Expanded(child: SingleChildScrollView(child: child)),
          GButton(action, onAction),
          if (second != null) ...[
            const SizedBox(height: 10),
            GButton(second!, onSecond, primary: false),
          ],
        ],
      ),
    );
  }
}

Widget featureList(BuildContext context, Vm vm) {
  final l = vm.l;
  Widget row(IconData i, String t, String s) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Glass(
      child: Row(
        children: [
          Icon(i, color: accentFg, size: 34),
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
