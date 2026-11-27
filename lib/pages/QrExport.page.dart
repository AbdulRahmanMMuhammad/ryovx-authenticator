import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'Base.page.dart';
import '../utils/Glass.utils.dart';
import '../utils/Shared.utils.dart';
import '../utils/Vm.utils.dart';

class QrExportPage extends BaseStatefulPage {
  final List<String> ids;
  const QrExportPage({super.key, required super.vm, required this.ids});

  @override
  State<QrExportPage> createState() => _QrExportPageState();
}

class _QrExportPageState extends BasePageState<QrExportPage> {
  @override
  String get pageName => 'transfer';

  List<String> links = [];
  int skipped = 0, pg = 0;
  String? err;
  bool started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  @override
  void dispose() {
    links = [];
    super.dispose();
  }

  Future<void> load() async {
    final vm = widget.vm;
    final pw = await askAppPw(context, vm);
    if (pw == null) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final r = await vm.interopExport(widget.ids, appPw: pw);
    if (!mounted) return;
    if (r['ok'] == true) {
      setState(() {
        links = List<String>.from(r['links'] as List);
        skipped = (r['skipped'] as num?)?.toInt() ?? 0;
      });
    } else {
      setState(() => err = vm.reauthErr(r['err']));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.vm.l;
    return GPage(
      title: l.t('qx_title'),
      backLabel: l.t('back'),
      children: [
        hintText(context, l.t('qx_note')),
        const SizedBox(height: 18),
        if (links.isNotEmpty) ...[
          Center(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Semantics(
                label: l.t('qx_title'),
                child: QrImageView(
                  data: links[pg],
                  size: 280,
                  backgroundColor: Colors.white,
                  errorCorrectionLevel: QrErrorCorrectLevel.L,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              '${l.t('qx_page')} ${pg + 1} / ${links.length}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          if (links.length > 1) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: GButton(
                    '‹',
                    pg > 0 ? () => setState(() => pg--) : null,
                    primary: false,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GButton(
                    '›',
                    pg < links.length - 1 ? () => setState(() => pg++) : null,
                    primary: false,
                  ),
                ),
              ],
            ),
          ],
          if (skipped > 0)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: hintText(context, '${l.t('qx_skip')}: $skipped', size: 14),
            ),
        ],
        errBox(err),
      ],
    );
  }
}
