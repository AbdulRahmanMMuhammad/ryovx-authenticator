import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'Glass.utils.dart';
import 'Vm.utils.dart';

Future<String?> askAppPw(
  BuildContext context,
  Vm vm, {
  bool force = false,
}) async {
  if (!vm.pwMode || (!force && vm.reauth != 'on')) return '';
  final c = TextEditingController();
  final r = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(vm.l.t('pw_reask')),
      content: GField(vm.l.t('pw_enter'), c, sensitive: true),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(vm.l.t('cancel')),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(c.text),
          child: Text(vm.l.t('unlock_pw')),
        ),
      ],
    ),
  );
  c.dispose();
  return r;
}

Future<void> push(BuildContext context, Widget w) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    settings: RouteSettings(name: w.runtimeType.toString()),
    builder: (_) => w,
  ),
);
const kRed = Color(0xFFFF453A);
Widget errBox(String? e) => e == null
    ? const SizedBox.shrink()
    : Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Semantics(
          liveRegion: true,
          child: Text(e, style: const TextStyle(color: kRed, fontSize: 15)),
        ),
      );
Widget hintText(BuildContext c, String t, {double size = 15}) => Text(
  t,
  style: TextStyle(fontSize: size, color: Theme.of(c).hintColor),
);
Future<String?> handleScanned(Vm vm, String text) async {
  final t = text.trim().toLowerCase();
  if (t.startsWith('otpauth-migration://')) return vm.migrate(text);
  if (t.startsWith('otpauth://')) return vm.addLink(text);
  return vm.l.t('scan_bad');
}

Future<String?> scanAndAdd(Vm vm) async {
  final r = await vm.scan();
  if (r['ok'] == true) return handleScanned(vm, r['text'] as String);
  if (r['err'] == 'cancel') return '';
  return vm.l.t('scan_fail');
}
