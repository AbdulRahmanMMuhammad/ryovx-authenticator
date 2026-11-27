import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'Base.page.dart';
import '../utils/Tour.utils.dart';
import '../utils/Glass.utils.dart';
import '../utils/Shared.utils.dart';

class MigratePage extends BaseStatefulPage {
  const MigratePage({super.key, required super.vm});

  @override
  State<MigratePage> createState() => _MigratePageState();
}

class _MigratePageState extends BasePageState<MigratePage> {
  @override
  String get pageName => 'transfer';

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
    final r = await handleScanned(widget.vm, link.text);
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
    return Tour.scope(
      6,
      (tc) => GPage(
        title: l.t('tr_link_import'),
        backLabel: l.t('back'),
        children: [
          hintText(context, l.t('migrate_body')),
          const SizedBox(height: 16),
          Tour.step(
            Tour.migrateField,
            l.page('tour'),
            'tour_migrate',
            GField(l.t('migrate_hint'), link, sensitive: true, lines: 4),
          ),
          errBox(err),
          const SizedBox(height: 20),
          GButton(l.t('migrate_go'), busy ? null : go),
        ],
      ),
    );
  }
}
