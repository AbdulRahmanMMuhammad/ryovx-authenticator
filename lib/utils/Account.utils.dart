import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart'
    show GlassQuality;

import '../cubit/Select.cubit.dart';

import '../pages/Home.page.dart';
import '../pages/Transfer.page.dart';
import 'Glass.utils.dart';
import 'Service.utils.dart';
import 'Shared.utils.dart';
import 'Vm.utils.dart';
import '../cubit/Codes.cubit.dart';

/// The seconds ring, and the only part of a card that follows the tick.
class _Tick extends StatelessWidget {
  final Vm vm;
  final String id;
  final bool hotp;
  const _Tick({required this.vm, required this.id, required this.hotp});

  @override
  Widget build(BuildContext context) => BlocBuilder<CodesCubit, CodesState>(
    bloc: vm.acc,
    buildWhen: (a, b) => a.codes[id]?.left != b.codes[id]?.left,
    builder: (context, _) {
      final ci = vm.codes[id];
      final low = !hotp && (ci?.left ?? 99) <= 5;
      return Ring(
        fraction: ci == null || ci.period == 0 ? 0 : ci.left / ci.period,
        low: low,
        child: Text(
          '${ci?.left ?? 0}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: low ? const Color(0xFFFF453A) : null,
          ),
        ),
      );
    },
  );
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
  Widget build(BuildContext context) => RepaintBoundary(
    child: BlocBuilder<CodesCubit, CodesState>(
      bloc: vm.acc,
      // Rebuild the card only when its code changes or when it crosses the
      // "about to roll" and "expiring" thresholds. The seconds themselves are
      // drawn by _Tick, so the card subtree no longer rebuilds every tick.
      buildWhen: (a, b) {
        final x = a.codes[item.id], y = b.codes[item.id];
        if (x?.code != y?.code || (x == null) != (y == null)) return true;
        final lx = x?.left ?? 99, ly = y?.left ?? 99;
        return (lx <= 5) != (ly <= 5) || (lx <= 7) != (ly <= 7);
      },
      builder: (context, _) => BlocBuilder<ListCubit, ListState>(
        bloc: vm.list,
        buildWhen: (a, b) =>
            a.selected.contains(item.id) != b.selected.contains(item.id) ||
            a.selected.isEmpty != b.selected.isEmpty,
        builder: (context, _) => _inner(context),
      ),
    ),
  );

  Widget _inner(BuildContext context) {
    final ci = vm.codes[item.id];
    final hidden = vm.codeHidden(item.id);
    final code = hidden ? '' : (ci?.code ?? '');
    final hotp = item.type == 'hotp';
    final low = !hotp && (ci?.left ?? 99) <= 5;
    final spoken = code.split('').join(' ');
    final sub = item.subtitle;
    final sel = vm.selected.contains(item.id);
    final selecting = vm.selecting;
    return Semantics(
      container: true,
      selected: sel,
      label: hidden
          ? '${item.display}. ${vm.l.t('hidden_code')}'
          : '${item.display}. $spoken${low && (ci?.next ?? '').isNotEmpty ? '. ${vm.l.t('next_pre')} ${ci!.next.split('').join(' ')}' : ''}',
      value: hotp ? null : vm.l.n('seconds_n', ci?.left ?? 0),
      onTapHint: selecting
          ? null
          : (hidden ? vm.l.t('reveal_hint') : vm.l.t('copied')),
      child: Press(
        onTap: selecting
            ? () => vm.toggle(item.id)
            : (hidden
                  ? () => vm.revealCode(item.id)
                  : (code.isEmpty ? null : () => vm.copy(code))),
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
            quality: GlassQuality.standard,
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Text.rich(
                          TextSpan(
                            text: item.title,
                            children: [
                              if (sub.isNotEmpty)
                                TextSpan(
                                  text: '\n($sub)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w400,
                                    color: Theme.of(context).hintColor,
                                  ),
                                ),
                            ],
                          ),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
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
                                hidden ? '••• •••' : groupOf(code),
                                key: ValueKey(code),
                                style: TextStyle(
                                  fontSize: vm.big == 'on' ? 46 : 32,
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
                      if (!hidden &&
                          !hotp &&
                          (ci?.left ?? 99) <= 7 &&
                          (ci?.next ?? '').isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: ExcludeSemantics(
                            child: Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(
                                '${vm.l.t('next_pre')}  ${groupOf(ci!.next)}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Theme.of(context).hintColor,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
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
                    child: _Tick(vm: vm, id: item.id, hotp: hotp),
                  ),
                if (!selecting)
                  Semantics(
                    button: true,
                    label: vm.l.t('menu'),
                    child: Press(
                      onTap: () => _sheet(context),
                      child: SizedBox(
                        width: 48,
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
              if (widget.item.note.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  widget.item.note,
                  style: TextStyle(
                    fontSize: 15,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ],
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
              GButton(l.page('service').t('svc_open'), () {
                nav.pop();
                showServiceSettings(host, vm, widget.item.title);
              }, primary: false),
              const SizedBox(height: 10),
              GButton(l.t('edit_acc'), () {
                nav.pop();
                showEditAccount(host, vm, widget.item);
              }, primary: false),
              const SizedBox(height: 10),
              GButton(
                l.page('account').t(vm.isPinned(widget.item) ? 'unpin' : 'pin'),
                () {
                  nav.pop();
                  vm.togglePin(widget.item);
                },
                primary: false,
              ),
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

Future<void> showEditAccount(BuildContext context, Vm vm, Item item) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => EditAccountSheet(vm: vm, item: item),
  );
}

class EditAccountSheet extends StatefulWidget {
  final Vm vm;
  final Item item;
  const EditAccountSheet({super.key, required this.vm, required this.item});

  @override
  State<EditAccountSheet> createState() => _EditAccountSheetState();
}

class _EditAccountSheetState extends State<EditAccountSheet> {
  late final issuer = TextEditingController(text: widget.item.issuer);
  late final name = TextEditingController(text: widget.item.name);
  late final note = TextEditingController(text: widget.item.note);
  bool busy = false;

  @override
  void dispose() {
    issuer.dispose();
    name.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final vm = widget.vm;
    if (name.text.trim().isEmpty) return;
    final nav = Navigator.of(context);
    setState(() => busy = true);
    final e = await vm.updateAccount(
      widget.item.id,
      issuer.text,
      name.text,
      note: note.text,
    );
    if (e != null) vm.say(e);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.vm.l;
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
                l.t('edit_title'),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              GField(l.t('acc_issuer'), issuer),
              const SizedBox(height: 12),
              GField(l.t('acc_name'), name),
              const SizedBox(height: 12),
              GField(l.page('account').t('note'), note, lines: 3),
              const SizedBox(height: 16),
              GButton(l.t('save'), busy ? null : save),
              const SizedBox(height: 10),
              GButton(
                l.t('cancel'),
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
