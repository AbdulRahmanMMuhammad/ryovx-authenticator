import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'Base.page.dart';
import '../utils/Glass.utils.dart';
import '../utils/Shared.utils.dart';
import '../utils/Vm.utils.dart';

class ExportPage extends BaseStatefulPage {
  final List<String> ids;
  const ExportPage({super.key, required super.vm, this.ids = const []});

  @override
  State<ExportPage> createState() => _ExportPageState();
}

class _ExportPageState extends BasePageState<ExportPage> {
  @override
  String get pageName => 'transfer';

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
    final app = await askAppPw(context, widget.vm);
    if (app == null || !mounted) return;
    setState(() {
      err = null;
      busy = true;
    });
    final r = await widget.vm.export(p1.text, ids: widget.ids, appPw: app);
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
      title: l.t('tr_ryovx'),
      backLabel: l.t('back'),
      children: [
        hintText(context, l.t('export_note')),
        const SizedBox(height: 8),
        hintText(context, l.t('rac_note'), size: 13),
        const SizedBox(height: 16),
        GField(l.t('backup_pw'), p1, sensitive: true),
        const SizedBox(height: 12),
        GField(l.t('backup_pw2'), p2, sensitive: true),
        errBox(err),
        const SizedBox(height: 20),
        GButton(l.t('export_save'), busy ? null : go),
      ],
    );
  }
}
