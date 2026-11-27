import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'Base.page.dart';
import '../utils/Glass.utils.dart';
import '../utils/Shared.utils.dart';
import '../utils/Vm.utils.dart';

class ImportPage extends BaseStatefulPage {
  const ImportPage({super.key, required super.vm});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends BasePageState<ImportPage> {
  @override
  String get pageName => 'transfer';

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
          hintText(context, l.t('import_enter')),
          const SizedBox(height: 16),
          GField(l.t('backup_pw'), pw, sensitive: true),
          errBox(err),
          const SizedBox(height: 20),
          GButton(l.t('import_go'), busy ? null : go),
        ],
      ),
    );
  }
}
