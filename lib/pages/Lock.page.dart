import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'Base.page.dart';
import '../utils/Glass.utils.dart';
import '../utils/Vm.utils.dart';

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

class PwGate extends BaseStatefulPage {
  const PwGate({super.key, required super.vm});

  @override
  State<PwGate> createState() => _PwGateState();
}

class _PwGateState extends BasePageState<PwGate> {
  @override
  String get pageName => 'common';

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

class EraseButton extends BasePage {
  const EraseButton({super.key, required super.vm});

  @override
  String get pageName => 'lock';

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
