import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'brands.dart';
import 'glass.dart';
import 'home.dart';
import 'vm.dart';

class ViewBar extends StatelessWidget {
  final Vm vm;
  const ViewBar({super.key, required this.vm});

  Widget seg(
    BuildContext c,
    IconData i,
    String label,
    bool on,
    VoidCallback f,
  ) => Semantics(
    button: true,
    selected: on,
    label: label,
    child: Press(
      onTap: f,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 44,
        height: 38,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: on ? accent : Colors.transparent,
        ),
        child: Icon(
          i,
          size: 20,
          color: on ? Colors.white : Theme.of(c).hintColor,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = vm.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Glass(
          radius: 18,
          padding: const EdgeInsets.all(3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              seg(
                context,
                CupertinoIcons.list_bullet,
                l.t('view_list'),
                vm.view == 'list',
                () => vm.setView('list'),
              ),
              seg(
                context,
                CupertinoIcons.square_grid_2x2,
                l.t('view_grid'),
                vm.view == 'grid',
                () => vm.setView('grid'),
              ),
              seg(
                context,
                CupertinoIcons.folder,
                l.t('view_svc'),
                vm.view == 'service',
                () => vm.setView('service'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class TagRow extends StatelessWidget {
  final Vm vm;
  final VoidCallback onAddAccount;
  const TagRow({super.key, required this.vm, required this.onAddAccount});

  Widget chip(BuildContext c, String label, bool on, VoidCallback f) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 8),
    child: Semantics(
      button: true,
      selected: on,
      child: Press(
        onTap: f,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: on
                ? accent
                : (isDark(c)
                      ? Colors.white.withValues(alpha: .1)
                      : Colors.white.withValues(alpha: .7)),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: on ? Colors.white : null,
            ),
          ),
        ),
      ),
    ),
  );

  Widget iconBtn(BuildContext c, IconData i, String label, VoidCallback f) =>
      Semantics(
        button: true,
        label: label,
        child: Press(
          onTap: f,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(i, color: accentFg, size: 24),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = vm.l;
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          iconBtn(
            context,
            CupertinoIcons.tag,
            l.t('tags'),
            () => showTagManager(context, vm),
          ),
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                chip(
                  context,
                  l.t('tag_all'),
                  vm.filter.isEmpty,
                  () => vm.setFilter(vm.filter),
                ),
                for (final t in vm.allTags)
                  chip(
                    context,
                    vm.tagLabel(t),
                    vm.filter == 't:$t',
                    () => vm.setFilter('t:$t'),
                  ),
              ],
            ),
          ),
          iconBtn(
            context,
            CupertinoIcons.add_circled_solid,
            l.t('plus_menu'),
            () => showPlusMenu(context, vm, onAddAccount),
          ),
        ],
      ),
    );
  }
}

void showPlusMenu(BuildContext context, Vm vm, VoidCallback onAddAccount) {
  final l = vm.l;
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Glass(
        radius: 30,
        padding: const EdgeInsets.all(8),
        child: Material(
          color: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(
                  CupertinoIcons.qrcode_viewfinder,
                  color: accentFg,
                ),
                title: Text(l.t('add')),
                onTap: () {
                  Navigator.of(ctx).pop();
                  onAddAccount();
                },
              ),
              ListTile(
                leading: Icon(CupertinoIcons.square_grid_2x2, color: accentFg),
                title: Text(l.t('svc_add')),
                onTap: () {
                  Navigator.of(ctx).pop();
                  showServiceEditor(context, vm);
                },
              ),
              ListTile(
                leading: Icon(CupertinoIcons.tag, color: accentFg),
                title: Text(l.t('tag_new')),
                onTap: () {
                  Navigator.of(ctx).pop();
                  showTagManager(context, vm, focusNew: true);
                },
              ),
              ListTile(
                leading: Icon(CupertinoIcons.list_bullet, color: accentFg),
                title: Text(l.t('tags')),
                onTap: () {
                  Navigator.of(ctx).pop();
                  showTagManager(context, vm);
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void showTagManager(BuildContext context, Vm vm, {bool focusNew = false}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => TagManager(vm: vm, focusNew: focusNew),
  );
}

class TagManager extends StatefulWidget {
  final Vm vm;
  final bool focusNew;
  const TagManager({super.key, required this.vm, this.focusNew = false});

  @override
  State<TagManager> createState() => _TagManagerState();
}

class _TagManagerState extends State<TagManager> {
  final field = TextEditingController();

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  Future<void> add() async {
    final t = field.text.trim();
    final vm = widget.vm;
    if (t.isEmpty || t.length > 24 || vm.allTags.contains(t)) return;
    await vm.saveCustomTags([...vm.customTags, t]);
    field.clear();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final l = vm.l;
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
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * .7,
              ),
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
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final t in vm.allTags)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(CupertinoIcons.tag, color: accentFg),
                            title: Text(vm.tagLabel(t)),
                            subtitle: Text(
                              '${l.n('accounts_n', vm.items.where((i) => i.tags.contains(t)).length)}',
                            ),
                            trailing: IconButton(
                              tooltip: l.t('tag_del'),
                              icon: Icon(
                                vm.customTags.contains(t) ||
                                        !Vm.defaultTags.contains(t)
                                    ? CupertinoIcons.delete
                                    : CupertinoIcons.eye,
                                color: Theme.of(context).hintColor,
                              ),
                              onPressed: Vm.defaultTags.contains(t)
                                  ? () {
                                      vm.setFilter('t:$t');
                                      Navigator.of(context).pop();
                                    }
                                  : () => vm.deleteTag(t),
                            ),
                            onTap: () {
                              vm.setFilter('t:$t');
                              Navigator.of(context).pop();
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: GField(l.t('tag_new'), field)),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 90,
                        child: GButton(l.t('tag_add'), add, primary: false),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ServiceTile extends StatelessWidget {
  final Vm vm;
  final String name;
  final int count;
  const ServiceTile({
    super.key,
    required this.vm,
    required this.name,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          '$name. ${vm.svc[Vm.svcKey(name)]?['d'] ?? ''} ${vm.l.n('accounts_n', count)}',
      child: Press(
        onTap: () => vm.openService(name),
        child: Glass(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ServiceMark(name, vm.svc, size: 52),
              const SizedBox(height: 10),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                vm.l.n('accounts_n', count),
                style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).hintColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AccountTile extends StatelessWidget {
  final Vm vm;
  final Item item;
  final void Function(String id) onDelete;
  const AccountTile({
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
    final sel = vm.selected.contains(item.id);
    final selecting = vm.selecting;
    return Semantics(
      container: true,
      selected: sel,
      label: '${item.display}. ${code.split('').join(' ')}',
      child: Press(
        onTap: selecting
            ? () => vm.toggle(item.id)
            : (code.isEmpty ? null : () => vm.copy(code)),
        onLong: () => vm.toggle(item.id),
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
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ExcludeSemantics(
                  child: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ExcludeSemantics(
                  child: Text(
                    item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                ),
                ExcludeSemantics(
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _g(code),
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: low ? const Color(0xFFFF453A) : accentFg,
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    if (selecting)
                      Icon(
                        sel
                            ? CupertinoIcons.checkmark_circle_fill
                            : CupertinoIcons.circle,
                        color: sel ? accentFg : Theme.of(context).hintColor,
                        size: 22,
                      )
                    else if (hotp)
                      Press(
                        onTap: () => vm.hotpNext(item.id),
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: Icon(
                            CupertinoIcons.arrow_clockwise_circle_fill,
                            color: accentFg,
                            size: 26,
                          ),
                        ),
                      )
                    else
                      ExcludeSemantics(
                        child: Text(
                          '${ci?.left ?? 0}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: low ? const Color(0xFFFF453A) : accentFg,
                          ),
                        ),
                      ),
                    const Spacer(),
                    if (!selecting)
                      Press(
                        onTap: () =>
                            showAccountSheet(context, vm, item, onDelete),
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: Icon(
                            CupertinoIcons.ellipsis,
                            color: Theme.of(context).hintColor,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _g(String c) {
  if (c.length == 6) return '${c.substring(0, 3)} ${c.substring(3)}';
  if (c.length == 8) return '${c.substring(0, 4)} ${c.substring(4)}';
  return c;
}

void showServiceEditor(BuildContext context, Vm vm) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => ServiceEditor(vm: vm),
  );
}

class ServiceEditor extends StatefulWidget {
  final Vm vm;
  const ServiceEditor({super.key, required this.vm});

  @override
  State<ServiceEditor> createState() => _ServiceEditorState();
}

class _ServiceEditorState extends State<ServiceEditor> {
  final name = TextEditingController();
  final desc = TextEditingController();
  String logo = '';
  bool bad = false;

  @override
  void initState() {
    super.initState();
    name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    name.dispose();
    desc.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    final r = await widget.vm.pickLogo();
    if (!mounted) return;
    setState(() {
      if (r != null) logo = r;
      bad = r == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.vm.l;
    final ok = name.text.trim().isNotEmpty;
    final key = Vm.svcKey(name.text);
    final rec = {...widget.vm.svc};
    if (logo.isNotEmpty) {
      rec[key] = {'n': name.text.trim(), 'd': '', 'l': logo};
    }
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        child: Glass(
          radius: 30,
          padding: const EdgeInsets.all(16),
          child: Material(
            color: Colors.transparent,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l.t('svc_add'),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  GField(l.t('svc_name'), name),
                  const SizedBox(height: 10),
                  GField(l.t('svc_desc'), desc, lines: 2),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      ServiceMark(name.text, rec, size: 52),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          '${l.t('svc_logo')}: ${logo.isEmpty ? l.t('svc_auto') : ''}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: GButton(l.t('svc_pick'), pick, primary: false),
                      ),
                      if (logo.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: GButton(
                            l.t('svc_auto'),
                            () => setState(() => logo = ''),
                            primary: false,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (bad)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        l.t('svc_err'),
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ),
                  const SizedBox(height: 14),
                  GButton(
                    l.t('save'),
                    ok
                        ? () async {
                            final nav = Navigator.of(context);
                            final done = await widget.vm.saveService(
                              name.text,
                              desc.text,
                              logo,
                            );
                            if (!mounted) return;
                            if (done) {
                              nav.pop();
                            } else {
                              setState(() => bad = true);
                            }
                          }
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
