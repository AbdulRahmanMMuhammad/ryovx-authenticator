import 'dart:async';

import 'package:flutter/cupertino.dart';

import 'Base.page.dart';
import '../utils/Tour.utils.dart';
import '../utils/Glass.utils.dart';
import '../utils/Shared.utils.dart';

class AddPage extends BaseStatefulPage {
  const AddPage({super.key, required super.vm});

  @override
  State<AddPage> createState() => _AddPageState();
}

class _AddPageState extends BasePageState<AddPage> {
  @override
  String get pageName => 'add';

  int mode = 0, typeI = 0, algoI = 0;
  bool adv = false;
  final link = TextEditingController(),
      issuer = TextEditingController(),
      name = TextEditingController();
  final secret = TextEditingController(),
      digits = TextEditingController(text: '6'),
      period = TextEditingController(text: '30');
  String? err;
  bool busy = false;
  static const types = ['totp', 'hotp'];
  static const algos = ['SHA1', 'SHA256', 'SHA512'];

  @override
  void dispose() {
    link.dispose();
    issuer.dispose();
    name.dispose();
    secret.dispose();
    digits.dispose();
    period.dispose();
    super.dispose();
  }

  Future<void> scan() async {
    setState(() => busy = true);
    final r = await scanAndAdd(widget.vm);
    if (!mounted) return;
    setState(() {
      busy = false;
      err = (r == null || r.isEmpty) ? null : r;
    });
    if (r == null && widget.vm.items.isNotEmpty && widget.vm.message == null)
      Navigator.of(context).pop();
  }

  Future<void> save() async {
    setState(() => busy = true);
    final r = mode == 1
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
    return Tour.scope(
      1,
      (tc) => GPage(
        title: l.t('add'),
        backLabel: l.t('back'),
        trailing: Tour.help(tc, widget.vm, [
          Tour.addScan,
          Tour.addMode,
          Tour.addFields,
        ]),
        children: [
          Tour.step(
            Tour.addScan,
            l.page('tour'),
            'tour_add_scan',
            GButton(l.t('scan_qr'), busy ? null : scan),
          ),
          const SizedBox(height: 22),
          Tour.step(
            Tour.addMode,
            l.page('tour'),
            'tour_add_mode',
            Seg(
              labels: [l.t('manual'), l.t('link')],
              index: mode,
              onChanged: (i) => setState(() => mode = i),
            ),
          ),
          const SizedBox(height: 16),
          Tour.step(
            Tour.addFields,
            l.page('tour'),
            'tour_add_fields',
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: mode == 1
                  ? Column(
                      children: [
                        GField(
                          l.t('otp_link'),
                          link,
                          sensitive: true,
                          lines: 3,
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        GField(l.t('issuer'), issuer),
                        const SizedBox(height: 12),
                        GField(l.t('name'), name),
                        const SizedBox(height: 12),
                        GField(l.t('secret'), secret, sensitive: true),
                        const SizedBox(height: 16),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: hintText(context, l.t('type')),
                        ),
                        const SizedBox(height: 6),
                        Seg(
                          labels: const ['TOTP', 'HOTP'],
                          index: typeI,
                          onChanged: (i) => setState(() => typeI = i),
                        ),
                        const SizedBox(height: 8),
                        Press(
                          onTap: () => setState(() => adv = !adv),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Icon(
                                  adv
                                      ? CupertinoIcons.chevron_up
                                      : CupertinoIcons.chevron_down,
                                  size: 16,
                                  color: accentFg,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l.t('adv'),
                                  style: TextStyle(
                                    color: accentFg,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (adv)
                          Column(
                            children: [
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: hintText(context, l.t('algo')),
                              ),
                              const SizedBox(height: 6),
                              Seg(
                                labels: const ['SHA-1', 'SHA-256', 'SHA-512'],
                                index: algoI,
                                onChanged: (i) => setState(() => algoI = i),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: GField(
                                      l.t('digits'),
                                      digits,
                                      keyboard: TextInputType.number,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  if (typeI == 0)
                                    Expanded(
                                      child: GField(
                                        l.t('period'),
                                        period,
                                        keyboard: TextInputType.number,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                      ],
                    ),
            ),
          ),
          errBox(err),
          const SizedBox(height: 20),
          GButton(l.t('save'), busy ? null : save),
        ],
      ),
    );
  }
}
