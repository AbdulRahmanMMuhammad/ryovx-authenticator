import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'About.page.dart';
import 'Add.page.dart';
import 'Settings.page.dart';
import 'Transfer.page.dart';
import 'Export.page.dart';
import 'Base.page.dart';
import '../utils/Account.utils.dart';
import '../utils/Browse.utils.dart';
import '../utils/Glass.utils.dart';
import '../utils/Shared.utils.dart';
import '../utils/Tour.utils.dart';
import '../utils/Vm.utils.dart';

class Home extends BaseStatefulPage {
  const Home({super.key, required super.vm});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends BasePageState<Home> {
  @override
  String get pageName => 'common';

  final search = TextEditingController();

  Vm get vm => widget.vm;

  @override
  void initState() {
    super.initState();
    if (vm.openTransfer) {
      vm.openTransfer = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted)
          push(context, TransferPage(vm: vm)).then((_) => vm.transferClosed());
      });
    }
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> confirmDelete(List<String> ids) async {
    final l = vm.l;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('del_title')),
        content: Text('${ids.length}  ·  ${l.t('del_body')}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              l.t('del_go'),
              style: const TextStyle(color: Color(0xFFFF453A)),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final pw = await askAppPw(context, vm);
    if (pw == null) return;
    final e = await vm.deleteMany(ids, appPw: pw);
    if (e != null) vm.say(e);
  }

  void menu() {
    final l = vm.l;
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: l.t('close'),
      barrierColor: Colors.black.withValues(alpha: .25),
      transitionDuration: const Duration(milliseconds: 220),
      transitionBuilder: (c, a, _, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(
            begin: .92,
            end: 1.0,
          ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
          alignment: Directionality.of(c) == TextDirection.rtl
              ? Alignment.topLeft
              : Alignment.topRight,
          child: child,
        ),
      ),
      pageBuilder: (ctx, _, __) {
        Widget item(IconData i, String t, Widget Function() page) => Press(
          onTap: () {
            Navigator.of(ctx).pop();
            push(context, page());
          },
          child: SizedBox(
            height: 48,
            child: Row(
              children: [
                Icon(i, color: accentFg, size: 24),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    t,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        return SafeArea(
          child: Align(
            alignment: AlignmentDirectional.topEnd,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 62, 16, 0),
              child: SizedBox(
                width: 270,
                child: Material(
                  color: Colors.transparent,
                  child: Glass(
                    radius: 26,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        item(
                          CupertinoIcons.arrow_right_arrow_left,
                          l.t('m_transfer'),
                          () => TransferPage(vm: vm),
                        ),
                        Press(
                          onTap: () {
                            Navigator.of(ctx).pop();
                            vm.requestTour();
                          },
                          child: SizedBox(
                            height: 48,
                            child: Row(
                              children: [
                                Icon(
                                  CupertinoIcons.question_circle,
                                  color: accentFg,
                                  size: 24,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    l.t('m_how'),
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        item(
                          CupertinoIcons.gear_alt,
                          l.t('settings'),
                          () => SettingsPage(vm: vm),
                        ),
                        item(
                          CupertinoIcons.info_circle,
                          l.t('m_about'),
                          () => AboutPage(vm: vm),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget topBar() {
    final l = vm.l;
    if (vm.selecting) {
      Widget act(
        IconData i,
        String label,
        VoidCallback f, {
        bool danger = false,
      }) => Semantics(
        button: true,
        label: label,
        child: Press(
          onTap: f,
          child: SizedBox(
            width: 46,
            height: 48,
            child: Icon(
              i,
              color: danger ? const Color(0xFFFF453A) : accentFg,
              size: 24,
            ),
          ),
        ),
      );
      final ids = vm.selected.toList();
      return Row(
        children: [
          Semantics(
            button: true,
            label: l.t('close'),
            child: Press(
              onTap: vm.clearSel,
              child: const SizedBox(
                width: 48,
                height: 48,
                child: Icon(CupertinoIcons.xmark, size: 22),
              ),
            ),
          ),
          Expanded(
            child: Text(
              l.n('selected_n', vm.selected.length),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          act(CupertinoIcons.check_mark_circled, l.t('sel_all'), vm.selectAll),
          act(
            CupertinoIcons.tag,
            l.t('tags'),
            () => showTags(
              context,
              vm,
              ids,
              current: ids.length == 1 ? _tagsOf(vm, ids.first) : null,
            ),
          ),
          act(
            CupertinoIcons.arrow_up_right_square,
            l.t('tr_export'),
            () => push(context, TransferPage(vm: vm, ids: ids)),
          ),
          act(
            CupertinoIcons.delete,
            l.t('delete'),
            () => confirmDelete(ids),
            danger: true,
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          child: Tour.step(
            Tour.search,
            l.page('tour'),
            'tour_search',
            Glass(
              radius: 24,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.search,
                      size: 20,
                      color: Theme.of(context).hintColor,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: search,
                        onChanged: vm.setQuery,
                        style: const TextStyle(fontSize: 17),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: l.t('search'),
                          isDense: false,
                          contentPadding: EdgeInsets.symmetric(vertical: 13),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(24)),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Tour.step(
          Tour.menu,
          l.page('tour'),
          'tour_menu2',
          Semantics(
            button: true,
            label: l.t('menu'),
            child: Press(
              onTap: menu,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Icon(
                  CupertinoIcons.line_horizontal_3,
                  color: accentFg,
                  size: 28,
                ),
              ),
            ),
          ),
          shape: const CircleBorder(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final l = vm.l;
        if (vm.tourPending) {
          vm.tourPending = false;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return;
            Tour.begin(vm);
            Tour.startHome(context);
          });
        }
        final children = <Widget>[];
        if (vm.vaultError) {
          children.add(
            Text(
              l.t('err_vault'),
              style: const TextStyle(
                color: Color(0xFFFF453A),
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
          children.add(const SizedBox(height: 12));
          children.add(GButton(l.t('retry'), vm.retryVault, primary: false));
          children.add(const SizedBox(height: 12));
          if (!vm.confirmReset) {
            children.add(
              GButton(
                l.t('reset_vault'),
                () {
                  vm.confirmReset = true;
                  vm.ui();
                },
                primary: false,
                danger: true,
              ),
            );
          } else {
            children.add(
              Text(l.t('reset_body'), style: const TextStyle(fontSize: 15)),
            );
            children.add(const SizedBox(height: 12));
            children.add(GButton(l.t('reset_go'), vm.resetVault, danger: true));
            children.add(const SizedBox(height: 10));
            children.add(
              GButton(l.t('cancel'), () {
                vm.confirmReset = false;
                vm.ui();
              }, primary: false),
            );
          }
        } else if (vm.items.isEmpty) {
          children.add(
            SizedBox(height: MediaQuery.of(context).size.height * .16),
          );
          children.add(
            Center(
              child: Icon(
                CupertinoIcons.shield_lefthalf_fill,
                size: 72,
                color: accent.withValues(alpha: .85),
              ),
            ),
          );
          children.add(const SizedBox(height: 18));
          children.add(
            Center(
              child: Text(
                l.t('empty_head'),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          );
          children.add(const SizedBox(height: 28));
          children.add(
            GButton(l.t('empty_go'), () => push(context, TransferPage(vm: vm))),
          );
          children.add(const SizedBox(height: 12));
          children.add(
            GButton(
              l.t('empty_new'),
              () => push(context, AddPage(vm: vm)),
              primary: false,
            ),
          );
        } else {
          final list = vm.visible;
          void addAcc() => push(context, AddPage(vm: vm));
          if (vm.backupDue) {
            children.add(BackupBanner(vm: vm));
            children.add(const SizedBox(height: 10));
          }
          children.add(ViewBar(vm: vm));
          children.add(const SizedBox(height: 6));
          children.add(TagRow(vm: vm, onAddAccount: addAcc));
          children.add(const SizedBox(height: 6));
          Widget card(Item i) => AccountCard(
            vm: vm,
            item: i,
            onDelete: (id) => confirmDelete([id]),
          );
          Widget tileGrid(List<Widget> tiles, double ratio) => GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: ratio,
            children: tiles,
          );
          if (vm.view == 'service' && vm.openSvc.isEmpty) {
            final g = vm.serviceGroups;
            children.add(
              tileGrid([
                for (final e in g.entries)
                  ServiceTile(vm: vm, name: e.key, count: e.value.length),
              ], 0.95),
            );
          } else {
            if (vm.view == 'service') {
              children.add(
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Press(
                    onTap: () => vm.openService(''),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Directionality.of(context) == TextDirection.rtl
                                ? CupertinoIcons.chevron_right
                                : CupertinoIcons.chevron_left,
                            color: accentFg,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            vm.openSvc,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: accentFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
              final sd = vm.svc[Vm.svcKey(vm.openSvc)]?['d'] ?? '';
              if (sd.isNotEmpty) {
                children.add(
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      sd,
                      style: TextStyle(color: Theme.of(context).hintColor),
                    ),
                  ),
                );
              }
            }
            if (vm.view == 'grid') {
              children.add(
                tileGrid([
                  for (final i in list)
                    AccountTile(
                      vm: vm,
                      item: i,
                      onDelete: (id) => confirmDelete([id]),
                    ),
                ], 0.9),
              );
            } else {
              for (var i = 0; i < list.length; i++) {
                children.add(
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: i == 0
                        ? Tour.step(
                            Tour.card,
                            l.page('tour'),
                            'tour_card',
                            card(list[i]),
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(26),
                              ),
                            ),
                          )
                        : card(list[i]),
                  ),
                );
              }
            }
          }
          children.add(const SizedBox(height: 8));
          children.add(
            GButton(l.t('add'), () => push(context, AddPage(vm: vm))),
          );
          children.add(const SizedBox(height: 60));
        }
        return PopScope(
          canPop: !vm.selecting && vm.openSvc.isEmpty,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (vm.selecting) {
              vm.clearSel();
            } else {
              vm.openService('');
            }
          },
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: Backdrop(
              child: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  children: [topBar(), const SizedBox(height: 16), ...children],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

List<String>? _tagsOf(Vm vm, String id) {
  for (final i in vm.items) {
    if (i.id == id) return i.tags;
  }
  return null;
}

String groupOf(String c) {
  if (c.length == 6) return '${c.substring(0, 3)} ${c.substring(3)}';
  if (c.length == 8) return '${c.substring(0, 4)} ${c.substring(4)}';
  return c;
}

class BackupBanner extends StatelessWidget {
  final Vm vm;
  const BackupBanner({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    final l = vm.l;
    return Semantics(
      container: true,
      child: Glass(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.t('bk_t'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(vm.backupAt == 0 ? l.t('bk_never') : l.t('bk_old')),
            const SizedBox(height: 10),
            GButton(l.t('bk_go'), () => push(context, ExportPage(vm: vm))),
            const SizedBox(height: 8),
            GButton(l.t('bk_later'), vm.snoozeBackup, primary: false),
          ],
        ),
      ),
    );
  }
}
