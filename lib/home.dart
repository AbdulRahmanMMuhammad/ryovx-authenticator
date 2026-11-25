import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'browse.dart';
import 'glass.dart';
import 'pages.dart';
import 'vm.dart';

Future<String?> askAppPw(BuildContext context, Vm vm) async {
  if (!vm.pwMode || vm.reauth != 'on') return '';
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

void push(BuildContext context, Widget w) =>
    Navigator.of(context).push(CupertinoPageRoute(builder: (_) => w));

class Home extends StatefulWidget {
  final Vm vm;
  const Home({super.key, required this.vm});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final search = TextEditingController();

  Vm get vm => widget.vm;

  @override
  void initState() {
    super.initState();
    if (vm.openTransfer) {
      vm.openTransfer = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) push(context, TransferPage(vm: vm));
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
            height: 54,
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
                        item(
                          CupertinoIcons.question_circle,
                          l.t('m_how'),
                          () => HowPage(vm: vm),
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
              current: ids.length == 1
                  ? vm.items.firstWhere((i) => i.id == ids.first).tags
                  : null,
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
          child: Glass(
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
                        isCollapsed: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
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
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final l = vm.l;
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
                    child: card(list[i]),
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

String _group(String c) {
  if (c.length == 6) return '${c.substring(0, 3)} ${c.substring(3)}';
  if (c.length == 8) return '${c.substring(0, 4)} ${c.substring(4)}';
  return c;
}

class AccountCard extends StatelessWidget {
  final Vm vm;
  final Item item;
  final void Function(String id) onDelete;
  const AccountCard({
    super.key,
    required this.vm,
    required this.item,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final ci = vm.codes[item.id];
    final code = ci?.code ?? '';
    final hotp = item.type == 'hotp';
    final low = !hotp && (ci?.left ?? 99) <= 5;
    final spoken = code.split('').join(' ');
    final sub = item.subtitle;
    final sel = vm.selected.contains(item.id);
    final selecting = vm.selecting;
    return Semantics(
      container: true,
      selected: sel,
      label: '${item.title}. $sub. $spoken',
      value: hotp ? null : vm.l.n('seconds_n', ci?.left ?? 0),
      onTapHint: selecting ? null : vm.l.t('copied'),
      child: Press(
        onTap: selecting
            ? () => vm.toggle(item.id)
            : (code.isEmpty ? null : () => vm.copy(code)),
        onLong: () => selecting ? vm.toggle(item.id) : vm.toggle(item.id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: sel ? accent : Colors.transparent,
              width: 2,
            ),
          ),
          child: Glass(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 8, 16),
            child: Row(
              children: [
                if (selecting)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 12),
                    child: Icon(
                      sel
                          ? CupertinoIcons.checkmark_circle_fill
                          : CupertinoIcons.circle,
                      color: sel ? accentFg : Theme.of(context).hintColor,
                      size: 26,
                    ),
                  ),
                if (vm.icons == 'on')
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 14),
                    child: ServiceMark(item.title),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Text(
                          item.title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (sub.isNotEmpty)
                        ExcludeSemantics(
                          child: Text(
                            sub,
                            style: TextStyle(
                              fontSize: 14,
                              color: Theme.of(context).hintColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      const SizedBox(height: 6),
                      ExcludeSemantics(
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 320),
                            transitionBuilder: (c, a) => FadeTransition(
                              opacity: a,
                              child: SlideTransition(
                                position: Tween(
                                  begin: const Offset(0, .25),
                                  end: Offset.zero,
                                ).animate(a),
                                child: c,
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                _group(code),
                                key: ValueKey(code),
                                style: TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  letterSpacing: 1.5,
                                  color: low
                                      ? const Color(0xFFFF453A)
                                      : accentFg,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (item.tags.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final t in item.tags)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    color: accent.withValues(alpha: .15),
                                  ),
                                  child: Text(
                                    vm.tagLabel(t),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: accentFg,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                if (hotp)
                  Semantics(
                    button: true,
                    label: vm.l.t('next_code'),
                    child: Press(
                      onTap: () => vm.hotpNext(item.id),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(
                          CupertinoIcons.arrow_clockwise_circle_fill,
                          color: accentFg,
                          size: 34,
                        ),
                      ),
                    ),
                  )
                else
                  ExcludeSemantics(
                    child: Ring(
                      fraction: ci == null || ci.period == 0
                          ? 0
                          : ci.left / ci.period,
                      low: low,
                      child: Text(
                        '${ci?.left ?? 0}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: low ? const Color(0xFFFF453A) : null,
                        ),
                      ),
                    ),
                  ),
                if (!selecting)
                  Semantics(
                    button: true,
                    label: vm.l.t('menu'),
                    child: Press(
                      onTap: () => _sheet(context),
                      child: SizedBox(
                        width: 40,
                        height: 48,
                        child: Icon(
                          CupertinoIcons.ellipsis,
                          color: Theme.of(context).hintColor,
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _sheet(BuildContext context) =>
      showAccountSheet(context, vm, item, onDelete);
}

void showAccountSheet(
  BuildContext context,
  Vm vm,
  Item item,
  void Function(String id) onDelete,
) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => DetailSheet(vm: vm, item: item, onDelete: onDelete),
  );
}

class DetailSheet extends StatefulWidget {
  final Vm vm;
  final Item item;
  final void Function(String id) onDelete;
  const DetailSheet({
    super.key,
    required this.vm,
    required this.item,
    required this.onDelete,
  });

  @override
  State<DetailSheet> createState() => _DetailSheetState();
}

class _DetailSheetState extends State<DetailSheet> {
  String? secret;

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final l = vm.l;
    final nav = Navigator.of(context);
    final host = vm.navKey.currentContext ?? context;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        14,
        0,
        14,
        14 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Glass(
        radius: 34,
        padding: const EdgeInsets.all(22),
        child: Material(
          color: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.item.title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (widget.item.subtitle.isNotEmpty)
                Text(
                  widget.item.subtitle,
                  style: TextStyle(
                    fontSize: 15,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              const SizedBox(height: 18),
              if (secret != null) ...[
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: SelectableText(
                    secret!,
                    style: const TextStyle(
                      fontSize: 18,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (secret == null)
                GButton(l.t('reveal'), () async {
                  final pw = await askAppPw(context, vm);
                  if (pw == null) return;
                  final r = await vm.reveal(widget.item.id, appPw: pw);
                  if (r['ok'] == true && mounted) {
                    setState(() => secret = r['secret'] as String);
                  } else if (r['err'] == 'badpw') {
                    vm.say(l.t('pw_bad'));
                  }
                }, primary: false),
              const SizedBox(height: 10),
              GButton(l.t('tags'), () {
                nav.pop();
                showTags(host, vm, [widget.item.id], current: widget.item.tags);
              }, primary: false),
              const SizedBox(height: 10),
              GButton(l.t('tr_export'), () {
                nav.pop();
                push(host, TransferPage(vm: vm, ids: [widget.item.id]));
              }, primary: false),
              const SizedBox(height: 10),
              GButton(
                l.t('delete'),
                () {
                  nav.pop();
                  widget.onDelete(widget.item.id);
                },
                primary: false,
                danger: true,
              ),
              const SizedBox(height: 10),
              GButton(
                l.t('close'),
                () => Navigator.of(context).pop(),
                primary: false,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showTags(
  BuildContext context,
  Vm vm,
  List<String> ids, {
  List<String>? current,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => TagSheet(vm: vm, ids: ids, current: current),
  );
}

class TagSheet extends StatefulWidget {
  final Vm vm;
  final List<String> ids;
  final List<String>? current;
  const TagSheet({
    super.key,
    required this.vm,
    required this.ids,
    this.current,
  });

  @override
  State<TagSheet> createState() => _TagSheetState();
}

class _TagSheetState extends State<TagSheet> {
  late final Set<String> on = {...?widget.current};
  final field = TextEditingController();

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  Future<void> addNew() async {
    final t = field.text.trim();
    if (t.isEmpty || t.length > 24) return;
    final vm = widget.vm;
    if (!vm.allTags.contains(t)) await vm.saveCustomTags([...vm.customTags, t]);
    field.clear();
    setState(() => on.add(t));
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final l = vm.l;
    final single = widget.ids.length == 1;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => Padding(
        padding: EdgeInsets.fromLTRB(
          14,
          0,
          14,
          14 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Glass(
          radius: 34,
          padding: const EdgeInsets.all(22),
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.t('tags'),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in vm.allTags)
                      FilterChip(
                        label: Text(vm.tagLabel(t)),
                        selected: on.contains(t),
                        onSelected: (v) =>
                            setState(() => v ? on.add(t) : on.remove(t)),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: GField(l.t('tag_new'), field)),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 90,
                      child: GButton(l.t('tag_add'), addNew, primary: false),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                GButton(l.t('tag_apply'), () async {
                  final nav = Navigator.of(context);
                  final e = await vm.setTags(
                    widget.ids,
                    on.toList(),
                    single ? 'set' : 'add',
                  );
                  if (e != null) vm.say(e);
                  nav.pop();
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ServiceMark extends StatelessWidget {
  final String name;
  const ServiceMark(this.name, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = name.trim();
    final c = t.isEmpty
        ? '?'
        : String.fromCharCode(t.runes.first).toUpperCase();
    final hue = (t.runes.fold<int>(7, (a, b) => (a * 31 + b) & 0xFFFF) % 360)
        .toDouble();
    final col = HSLColor.fromAHSL(1, hue, .45, .38).toColor();
    return ExcludeSemantics(
      child: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          color: col,
        ),
        child: Text(
          c,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
