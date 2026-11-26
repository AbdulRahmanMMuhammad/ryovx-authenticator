import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'Glass.utils.dart';
import 'Shared.utils.dart';
import 'LegalData.utils.dart';
import 'Vm.utils.dart';

const legalVersion = 'legal-v4';
List<(String, String, bool)> legalText(String kind, String code) =>
    legalData['$kind-$code'] ?? legalData['$kind-en']!;

class LegalDocPage extends StatefulWidget {
  final Vm vm;
  final String kind;
  final VoidCallback? onRead;
  const LegalDocPage({
    super.key,
    required this.vm,
    required this.kind,
    this.onRead,
  });

  @override
  State<LegalDocPage> createState() => _LegalDocPageState();
}

class _LegalDocPageState extends State<LegalDocPage> {
  final sc = ScrollController();
  bool fired = false;
  bool lastBuilt = false;

  void _check() {
    if (fired || !lastBuilt || !sc.hasClients || widget.onRead == null) return;
    final p = sc.position;
    if (p.pixels >= p.maxScrollExtent - 24) {
      fired = true;
      widget.onRead!();
    }
  }

  @override
  void initState() {
    super.initState();
    sc.addListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    sc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final lp = vm.l.page('legal');
    final items = legalText(widget.kind, vm.code);
    final hint = Theme.of(context).hintColor;
    return GlassScaffold(
      background: const Backdrop(child: SizedBox.expand()),
      appBar: GlassAppBar(
        leading: GlassIconButton(
          icon: Icon(CupertinoIcons.back, color: fgOf(context)),
          semanticLabel: vm.l.t('back'),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        minimum: const EdgeInsets.only(bottom: 12),
        child: ListView.builder(
          controller: sc,
          padding: const EdgeInsets.fromLTRB(24, 56, 24, 28),
          itemCount: items.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Semantics(
                  header: true,
                  child: Text(
                    lp.t(
                      widget.kind == 'eula' ? 'eula_title' : 'privacy_title',
                    ),
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            }
            if (i == items.length) {
              lastBuilt = true;
              WidgetsBinding.instance.addPostFrameCallback((_) => _check());
            }
            final e = items[i - 1];
            final head = e.$3;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (e.$1.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: head ? 18 : 10, bottom: 4),
                    child: Text(
                      e.$1,
                      style: TextStyle(
                        fontSize: head ? 22 : 16,
                        fontWeight: head ? FontWeight.w800 : FontWeight.w700,
                        color: head ? fgOf(context) : null,
                      ),
                    ),
                  ),
                if (e.$2.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      e.$2,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.45,
                        color: hint,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class LegalAccept extends StatefulWidget {
  final Vm vm;
  final ValueChanged<bool> onChanged;
  const LegalAccept({super.key, required this.vm, required this.onChanged});

  @override
  State<LegalAccept> createState() => _LegalAcceptState();
}

class _LegalAcceptState extends State<LegalAccept> {
  final read = <String>{};
  final agreed = <String>{};

  Widget _card(String kind) {
    final vm = widget.vm;
    final l = vm.l;
    final lp = l.page('legal');
    final done = read.contains(kind);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Press(
        onTap: () => push(
          context,
          LegalDocPage(
            vm: vm,
            kind: kind,
            onRead: () {
              if (mounted) setState(() => read.add(kind));
            },
          ),
        ),
        child: Glass(
          padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 16, 16),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    kind == 'eula'
                        ? CupertinoIcons.doc_text_fill
                        : CupertinoIcons.lock_shield_fill,
                    color: fgOf(context),
                    size: 32,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lp.t(kind == 'eula' ? 'eula_title' : 'privacy_title'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          done ? l.t('legal_done') : l.t('legal_tap'),
                          style: TextStyle(
                            fontSize: 14,
                            color: Theme.of(context).hintColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    done
                        ? CupertinoIcons.checkmark_circle_fill
                        : CupertinoIcons.chevron_forward,
                    color: done ? fgOf(context) : Theme.of(context).hintColor,
                    size: 26,
                  ),
                ],
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: agreed.contains(kind) && done,
                activeColor: accent,
                title: Text(l.t('ob_agree')),
                onChanged: done
                    ? (v) {
                        setState(() {
                          v == true ? agreed.add(kind) : agreed.remove(kind);
                        });
                        widget.onChanged(agreed.length == 2);
                      }
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.vm.l;
    final ok = read.length == 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card('eula'),
        _card('privacy'),
        if (!ok)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              l.t('legal_need'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: Theme.of(context).hintColor,
              ),
            ),
          ),
      ],
    );
  }
}

Widget legalLinks(BuildContext context, Vm vm) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      GButton(
        vm.l.page('legal').t('eula_title'),
        () => push(context, LegalDocPage(vm: vm, kind: 'eula')),
        primary: false,
      ),
      const SizedBox(height: 8),
      GButton(
        vm.l.page('legal').t('privacy_title'),
        () => push(context, LegalDocPage(vm: vm, kind: 'privacy')),
        primary: false,
      ),
    ],
  );
}
