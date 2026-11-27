import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'Base.page.dart';
import '../utils/Glass.utils.dart';
import '../utils/Shared.utils.dart';
import '../utils/Vm.utils.dart';

class PwPage extends BaseStatefulPage {
  final String kind;
  const PwPage({super.key, required super.vm, required this.kind});

  @override
  State<PwPage> createState() => _PwPageState();
}

class _PwPageState extends BasePageState<PwPage> {
  @override
  String get pageName => 'lock';

  final cur = TextEditingController(),
      a = TextEditingController(),
      b = TextEditingController();
  String? err;
  bool busy = false;

  @override
  void dispose() {
    cur.dispose();
    a.dispose();
    b.dispose();
    super.dispose();
  }

  Future<void> go() async {
    final vm = widget.vm;
    final l = vm.l;
    final k = widget.kind;
    if (k == 'enable' || k == 'change') {
      if (a.text.length < 10) return setState(() => err = l.t('pw_len'));
      if (a.text != b.text) return setState(() => err = l.t('pw_diff'));
    }
    setState(() {
      busy = true;
      err = null;
    });
    final r = k == 'enable'
        ? await vm.setLock('password', newPw: a.text)
        : k == 'disable'
        ? await vm.setLock('device', appPw: cur.text)
        : k == 'none'
        ? await vm.setLock('none', appPw: cur.text)
        : await vm.changePw(cur.text, a.text);
    if (!mounted) return;
    cur.clear();
    a.clear();
    b.clear();
    setState(() {
      busy = false;
      err = (r == null || r.isEmpty) ? null : r;
    });
    if (r == null) {
      vm.say(l.t('pw_ok'));
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.vm.l;
    final k = widget.kind;
    return GPage(
      title: k == 'enable'
          ? l.t('pw_title')
          : k == 'disable'
          ? l.t('pw_to_dev')
          : k == 'none'
          ? l.t('pw_to_none')
          : l.t('pw_chg'),
      backLabel: l.t('back'),
      children: [
        if (k == 'change' ||
            ((k == 'disable' || k == 'none') && widget.vm.pwMode)) ...[
          GField(l.t('pw_cur'), cur, sensitive: true),
          const SizedBox(height: 12),
        ],
        if (k == 'enable' || k == 'change') ...[
          GField(l.t('pw_new'), a, sensitive: true),
          const SizedBox(height: 12),
          GField(l.t('pw_rep'), b, sensitive: true),
          const SizedBox(height: 14),
          Text(
            l.t('pw_warn'),
            style: const TextStyle(fontSize: 14, color: kRed),
          ),
        ],
        errBox(err),
        const SizedBox(height: 20),
        GButton(l.t('save'), busy ? null : go),
      ],
    );
  }
}
