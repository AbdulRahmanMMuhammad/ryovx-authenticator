import 'package:flutter/cupertino.dart';

import 'Export.page.dart';
import 'Import.page.dart';
import 'Migrate.page.dart';
import 'QrExport.page.dart';
import 'Base.page.dart';
import 'PlainImport.page.dart';
import '../utils/Tour.utils.dart';
import '../utils/Vm.utils.dart';
import '../utils/Glass.utils.dart';
import '../utils/Shared.utils.dart';

class TransferPage extends BasePage {
  final List<String> ids;
  const TransferPage({super.key, required super.vm, this.ids = const []});

  @override
  String get pageName => 'transfer';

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
        return Tour.scope(
          2,
          (tc) => GPage(
            title: l.t('tr_title'),
            backLabel: l.t('back'),
            trailing: Tour.help(tc, vm, [Tour.trExport, Tour.trImport]),
            children: [
              Tour.step(
                Tour.trExport,
                l.page('tour'),
                'tour_tr_export',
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
                      hintText(context, l.t('tr_any_s')),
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
                        l.page('account').t('imp_plain'),
                        vm.vaultError
                            ? null
                            : () => push(context, PlainImportPage(vm: vm)),
                        primary: false,
                      ),
                      const SizedBox(height: 10),
                      GButton(
                        '${l.t('tr_export')}  ·  $scope',
                        has
                            ? () =>
                                  push(context, QrExportPage(vm: vm, ids: sel))
                            : null,
                        primary: false,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Tour.step(
                Tour.trImport,
                l.page('tour'),
                'tour_tr_import',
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
                      hintText(context, l.t('tr_ryovx_s')),
                      const SizedBox(height: 16),
                      GButton(
                        l.t('import'),
                        vm.vaultError ? null : vm.pickImport,
                      ),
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
              ),
            ],
          ),
        );
      },
    );
  }
}
