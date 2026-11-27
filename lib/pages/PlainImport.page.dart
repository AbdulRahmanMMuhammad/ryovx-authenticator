import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'Base.page.dart';
import '../utils/Tour.utils.dart';
import '../utils/Glass.utils.dart';
import '../utils/Plain.utils.dart';
import '../utils/Shared.utils.dart';
import '../utils/Vm.utils.dart';

class PlainImportPage extends BaseStatefulPage {
  const PlainImportPage({super.key, required super.vm});

  @override
  State<PlainImportPage> createState() => _PlainImportPageState();
}

class _PlainImportPageState extends BasePageState<PlainImportPage> {
  @override
  String get pageName => 'account';

  String? msg;
  bool busy = false;

  Future<void> go() async {
    final vm = widget.vm;
    final l = vm.l.page('account');
    setState(() {
      busy = true;
      msg = null;
    });
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final r = parsePlain(data?.text ?? '');
    if (r == null || r.uris.isEmpty) {
      if (mounted) {
        setState(() {
          busy = false;
          msg = l.t('imp_bad');
        });
      }
      return;
    }
    var ok = 0;
    var bad = r.skipped;
    for (final u in r.uris) {
      if (!mounted) return;
      if (await vm.addLink(u) == null) {
        ok++;
      } else {
        bad++;
      }
    }
    await Clipboard.setData(const ClipboardData(text: ''));
    if (!mounted) return;
    setState(() {
      busy = false;
      msg = '${l.t('imp_done')}: $ok  /  ${l.t('imp_skip')}: $bad';
    });
  }

  Future<void> export(String f) async {
    final vm = widget.vm;
    final app = await askAppPw(context, vm);
    if (app == null || !mounted) return;
    final e = await vm.plainExport(f, appPw: app);
    if (e != null) vm.say(e);
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final l = vm.l.page('account');
    return Tour.scope(
      7,
      (tc) => GPage(
        title: l.t('imp_plain'),
        backLabel: vm.l.t('back'),
        children: [
          hintText(context, l.t('imp_note')),
          errBox(msg),
          const SizedBox(height: 20),
          Tour.step(
            Tour.plainImport,
            vm.l.page('tour'),
            'tour_plain',
            GButton(l.t('imp_paste'), busy || vm.vaultError ? null : go),
          ),
          const SizedBox(height: 28),
          Text(
            l.t('exp_plain'),
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              l.t('exp_warn'),
              style: const TextStyle(color: kRed, fontSize: 15),
            ),
          ),
          for (final f in const ['aegis', '2fas', 'andotp']) ...[
            const SizedBox(height: 10),
            GButton(
              l.t('exp_$f'),
              busy || vm.vaultError ? null : () => export(f),
              primary: false,
            ),
          ],
        ],
      ),
    );
  }
}
