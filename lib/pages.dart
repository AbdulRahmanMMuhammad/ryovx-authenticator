import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'glass.dart';
import 'legal.dart';
import 'onboarding.dart';
import 'home.dart';
import 'vm.dart';

const _red = Color(0xFFFF453A);

Widget _err(String? e) => e == null
    ? const SizedBox.shrink()
    : Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Semantics(
          liveRegion: true,
          child: Text(e, style: const TextStyle(color: _red, fontSize: 15)),
        ),
      );

Widget _hint(BuildContext c, String t, {double size = 15}) => Text(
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

class AddPage extends StatefulWidget {
  final Vm vm;
  const AddPage({super.key, required this.vm});

  @override
  State<AddPage> createState() => _AddPageState();
}

class _AddPageState extends State<AddPage> {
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
    return GPage(
      title: l.t('add'),
      backLabel: l.t('back'),
      children: [
        GButton(l.t('scan_qr'), busy ? null : scan),
        const SizedBox(height: 22),
        Seg(
          labels: [l.t('manual'), l.t('link')],
          index: mode,
          onChanged: (i) => setState(() => mode = i),
        ),
        const SizedBox(height: 16),
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: mode == 1
              ? Column(
                  children: [
                    GField(l.t('otp_link'), link, sensitive: true, lines: 3),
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
                      child: _hint(context, l.t('type')),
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
                            child: _hint(context, l.t('algo')),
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
        _err(err),
        const SizedBox(height: 20),
        GButton(l.t('save'), busy ? null : save),
      ],
    );
  }
}

class TransferPage extends StatelessWidget {
  final Vm vm;
  final List<String> ids;
  const TransferPage({super.key, required this.vm, this.ids = const []});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final l = vm.l;
        final sel = ids.isNotEmpty ? ids : vm.selected.toList();
        final scope = sel.isEmpty
            ? l.t('tr_all')
            : '${l.t('tr_sel')} (${sel.length})';
        final has = vm.items.isNotEmpty && !vm.vaultError;
        if (vm.importReady) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted &&
                vm.importReady &&
                ModalRoute.of(context)?.isCurrent == true)
              push(context, ImportPage(vm: vm));
          });
        }
        return GPage(
          title: l.t('tr_title'),
          backLabel: l.t('back'),
          children: [
            Glass(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        CupertinoIcons.arrow_right_arrow_left_circle_fill,
                        color: accentFg,
                        size: 30,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l.t('tr_any'),
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _hint(context, l.t('tr_any_s')),
                  const SizedBox(height: 16),
                  GButton(l.t('tr_qr_import'), () async {
                    final e = await scanAndAdd(vm);
                    if (e != null && e.isNotEmpty) vm.say(e);
                  }),
                  const SizedBox(height: 10),
                  GButton(
                    l.t('tr_link_import'),
                    () => push(context, MigratePage(vm: vm)),
                    primary: false,
                  ),
                  const SizedBox(height: 10),
                  GButton(
                    '${l.t('tr_export')}  ·  $scope',
                    has
                        ? () => push(context, QrExportPage(vm: vm, ids: sel))
                        : null,
                    primary: false,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Glass(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        CupertinoIcons.lock_shield_fill,
                        color: accentFg,
                        size: 30,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l.t('tr_ryovx'),
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _hint(context, l.t('tr_ryovx_s')),
                  const SizedBox(height: 16),
                  GButton(l.t('import'), vm.vaultError ? null : vm.pickImport),
                  const SizedBox(height: 10),
                  GButton(
                    '${l.t('tr_export')}  ·  $scope',
                    has
                        ? () => push(context, ExportPage(vm: vm, ids: sel))
                        : null,
                    primary: false,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class QrExportPage extends StatefulWidget {
  final Vm vm;
  final List<String> ids;
  const QrExportPage({super.key, required this.vm, required this.ids});

  @override
  State<QrExportPage> createState() => _QrExportPageState();
}

class _QrExportPageState extends State<QrExportPage> {
  List<String> links = [];
  int skipped = 0, page = 0;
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
        _hint(context, l.t('qx_note')),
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
                  data: links[page],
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
              '${l.t('qx_page')} ${page + 1} / ${links.length}',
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
                    page > 0 ? () => setState(() => page--) : null,
                    primary: false,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GButton(
                    '›',
                    page < links.length - 1
                        ? () => setState(() => page++)
                        : null,
                    primary: false,
                  ),
                ),
              ],
            ),
          ],
          if (skipped > 0)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: _hint(context, '${l.t('qx_skip')}: $skipped', size: 14),
            ),
        ],
        _err(err),
      ],
    );
  }
}

class ExportPage extends StatefulWidget {
  final Vm vm;
  final List<String> ids;
  const ExportPage({super.key, required this.vm, this.ids = const []});

  @override
  State<ExportPage> createState() => _ExportPageState();
}

class _ExportPageState extends State<ExportPage> {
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
        _hint(context, l.t('export_note')),
        const SizedBox(height: 8),
        _hint(context, l.t('rac_note'), size: 13),
        const SizedBox(height: 16),
        GField(l.t('backup_pw'), p1, sensitive: true),
        const SizedBox(height: 12),
        GField(l.t('backup_pw2'), p2, sensitive: true),
        _err(err),
        const SizedBox(height: 20),
        GButton(l.t('export_save'), busy ? null : go),
      ],
    );
  }
}

class ImportPage extends StatefulWidget {
  final Vm vm;
  const ImportPage({super.key, required this.vm});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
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
          _hint(context, l.t('import_enter')),
          const SizedBox(height: 16),
          GField(l.t('backup_pw'), pw, sensitive: true),
          _err(err),
          const SizedBox(height: 20),
          GButton(l.t('import_go'), busy ? null : go),
        ],
      ),
    );
  }
}

class MigratePage extends StatefulWidget {
  final Vm vm;
  const MigratePage({super.key, required this.vm});

  @override
  State<MigratePage> createState() => _MigratePageState();
}

class _MigratePageState extends State<MigratePage> {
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
    return GPage(
      title: l.t('tr_link_import'),
      backLabel: l.t('back'),
      children: [
        _hint(context, l.t('migrate_body')),
        const SizedBox(height: 16),
        GField(l.t('migrate_hint'), link, sensitive: true, lines: 4),
        _err(err),
        const SizedBox(height: 20),
        GButton(l.t('migrate_go'), busy ? null : go),
      ],
    );
  }
}

class SettingsPage extends StatelessWidget {
  final Vm vm;
  const SettingsPage({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final l = vm.l;
        const themes = ['light', 'dark', 'system'];
        const langs = ['system', 'en', 'ar', 'ja', 'zh', 'ru'];
        return GPage(
          title: l.t('settings'),
          backLabel: l.t('back'),
          children: [
            Glass(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.t('theme'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Seg(
                    labels: [l.t('th_light'), l.t('th_dark'), l.t('th_dyn')],
                    index: themes.indexOf(vm.theme).clamp(0, 2),
                    onChanged: (i) => vm.setPref('theme', themes[i]),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    l.t('language'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < langs.length; i++)
                        Press(
                          onTap: () => vm.setPref('lang', langs[i]),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              color: vm.lang == langs[i]
                                  ? accent
                                  : accent.withValues(alpha: .12),
                            ),
                            child: Text(
                              [
                                l.t('system'),
                                'English',
                                'العربية',
                                '日本語',
                                '中文',
                                'Русский',
                              ][i],
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: vm.lang == langs[i]
                                    ? Colors.white
                                    : accentFg,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Glass(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.t('set_sec'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Seg(
                    labels: [l.t('sec_none'), l.t('sec_dev'), l.t('sec_pw')],
                    index: vm.noLock ? 0 : (vm.pwMode ? 2 : 1),
                    onChanged: (i) {
                      final cur = vm.noLock ? 0 : (vm.pwMode ? 2 : 1);
                      if (i == cur) return;
                      if (i == 0 && !vm.pwMode) {
                        vm.setLock('none').then((r) {
                          if (r != null) vm.say(r);
                        });
                        return;
                      }
                      push(
                        context,
                        PwPage(
                          vm: vm,
                          kind: i == 2
                              ? 'enable'
                              : (i == 1 ? 'disable' : 'none'),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  _hint(
                    context,
                    vm.noLock
                        ? l.t('sec_none_s')
                        : (vm.pwMode ? l.t('sec_pw_s') : l.t('sec_dev_s')),
                    size: 13,
                  ),
                  if (vm.pwMode) ...[
                    const SizedBox(height: 12),
                    GButton(
                      l.t('pw_chg'),
                      () => push(context, PwPage(vm: vm, kind: 'change')),
                      primary: false,
                    ),
                  ],
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      l.t('set_icons'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(l.t('set_icons_s')),
                    value: vm.icons == 'on',
                    onChanged: (v) => vm.setPref('icons', v ? 'on' : 'off'),
                  ),
                  if (!vm.noLock)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        l.t('sec_re'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(l.t('sec_re_s')),
                      value: vm.reauth == 'on',
                      onChanged: (v) => vm.setPref('reauth', v ? 'on' : 'off'),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class PwPage extends StatefulWidget {
  final Vm vm;
  final String kind;
  const PwPage({super.key, required this.vm, required this.kind});

  @override
  State<PwPage> createState() => _PwPageState();
}

class _PwPageState extends State<PwPage> {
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
      err = r;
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
            style: const TextStyle(fontSize: 14, color: _red),
          ),
        ],
        _err(err),
        const SizedBox(height: 20),
        GButton(l.t('save'), busy ? null : go),
      ],
    );
  }
}

class HowPage extends StatelessWidget {
  final Vm vm;
  const HowPage({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    final l = vm.l;
    const topics = [
      ('tu_add', CupertinoIcons.qrcode_viewfinder),
      ('tu_use', CupertinoIcons.hand_point_right),
      ('tu_move', CupertinoIcons.arrow_right_arrow_left),
      ('tu_lock', CupertinoIcons.lock_shield_fill),
    ];
    return GPage(
      title: l.t('how_title'),
      backLabel: l.t('back'),
      children: [
        featureList(context, vm),
        const SizedBox(height: 6),
        Text(
          l.t('tu_title'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        for (final t in topics)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Press(
              onTap: () => push(context, TutorialPage(vm: vm, topic: t.$1)),
              child: Glass(
                child: Row(
                  children: [
                    Icon(t.$2, color: accentFg, size: 26),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        l.t(t.$1),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(
                      CupertinoIcons.chevron_forward,
                      size: 16,
                      color: Theme.of(context).hintColor,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class TutorialPage extends StatefulWidget {
  final Vm vm;
  final String topic;
  const TutorialPage({super.key, required this.vm, required this.topic});

  @override
  State<TutorialPage> createState() => _TutorialPageState();
}

class _TutorialPageState extends State<TutorialPage> {
  int i = 0;

  @override
  Widget build(BuildContext context) {
    final l = widget.vm.l;
    final steps = l.t('${widget.topic}_b').split('|');
    final last = i == steps.length - 1;
    return GPage(
      title: l.t(widget.topic),
      backLabel: l.t('back'),
      children: [
        Glass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${i + 1} / ${steps.length}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: accentFg,
                ),
              ),
              const SizedBox(height: 10),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Text(
                  steps[i],
                  key: ValueKey(i),
                  style: const TextStyle(fontSize: 19, height: 1.45),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        GButton(
          last ? l.t('done') : l.t('cont'),
          () => last ? Navigator.of(context).pop() : setState(() => i++),
        ),
        if (i > 0) ...[
          const SizedBox(height: 10),
          GButton(l.t('back'), () => setState(() => i--), primary: false),
        ],
      ],
    );
  }
}

class AboutPage extends StatelessWidget {
  final Vm vm;
  const AboutPage({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    final l = vm.l;
    return GPage(
      title: l.t('m_about'),
      backLabel: l.t('back'),
      children: [
        Glass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: ExcludeSemantics(
                  child: Image.asset(
                    'assets/logo.png',
                    height: 110,
                    color: accentFg,
                    colorBlendMode: BlendMode.srcIn,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Ryovx',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: accentFg,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l.t('app'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              _hint(context, l.t('about_body')),
              const SizedBox(height: 14),
              _hint(context, l.t('ab_dev'), size: 13),
              Text(
                l.t('ab_name'),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (vm.code != 'ar')
                Text(
                  l.t('ab_name_ar'),
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              const SizedBox(height: 10),
              _hint(context, l.t('ab_own'), size: 13),
              const SizedBox(height: 6),
              _hint(context, l.t('ab_country'), size: 13),
              const SizedBox(height: 10),
              GButton(
                l.t('legal_link'),
                () => push(context, LegalPage(vm: vm)),
                primary: false,
              ),
              const SizedBox(height: 10),
              const SizedBox(height: 4),
              _hint(context, l.t('ab_copy'), size: 13),
              const SizedBox(height: 10),
              Directionality(
                textDirection: TextDirection.ltr,
                child: _hint(context, '0.3.4-test (10)', size: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
