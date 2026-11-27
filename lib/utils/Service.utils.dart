import 'package:flutter/material.dart';

import '../localization/l10n.dart';
import 'Brands.utils.dart';
import 'Glass.utils.dart';
import 'Shared.utils.dart';
import 'Vm.utils.dart';

Future<void> showServiceSettings(BuildContext context, Vm vm, String service) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => ServiceSheet(vm: vm, service: service),
  );
}

class ServiceSheet extends StatefulWidget {
  final Vm vm;
  final String service;
  const ServiceSheet({super.key, required this.vm, required this.service});

  @override
  State<ServiceSheet> createState() => _ServiceSheetState();
}

class _ServiceSheetState extends State<ServiceSheet> {
  late final TextEditingController domain;
  bool busy = false;
  String? msg;
  bool bad = false;

  @override
  void initState() {
    super.initState();
    domain = TextEditingController(text: widget.vm.domainOf(widget.service));
  }

  @override
  void dispose() {
    domain.dispose();
    super.dispose();
  }

  LPage get lp => widget.vm.l.page('service');

  Future<void> run(Future<String?> Function() job, String okText) async {
    setState(() {
      busy = true;
      msg = lp.t('svc_work');
      bad = false;
    });
    final e = await job();
    if (!mounted) return;
    setState(() {
      busy = false;
      bad = e != null;
      msg = e == null
          ? okText
          : switch (e) {
              'bad' => lp.t('svc_bad'),
              'dns' || 'net' || 'time' || 'tls' => lp.t('svc_fail_net'),
              'icon' ||
              'image' ||
              'status' ||
              'big' ||
              'redirect' ||
              'blocked' => lp.t('svc_fail_none'),
              _ => lp.t('svc_fail'),
            };
    });
  }

  Future<void> save() async {
    final vm = widget.vm;
    final raw = domain.text.trim();
    if (raw.isEmpty) {
      await run(() async {
        await vm.clearService(widget.service);
        return null;
      }, lp.t('svc_nodom'));
      return;
    }
    if (Vm.normalizeDomain(raw) == null) {
      setState(() {
        bad = true;
        msg = lp.t('svc_bad');
      });
      return;
    }
    await run(() async {
      final e = await vm.saveDomain(widget.service, raw);
      if (e != null) return e;
      return vm.fetchIcon(widget.service);
    }, lp.t('svc_ok'));
    if (mounted) domain.text = vm.domainOf(widget.service);
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final has = vm.domainOf(widget.service).isNotEmpty;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        14,
        0,
        14,
        14 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Glass(
        solid: true,
        radius: 34,
        padding: const EdgeInsets.all(22),
        child: Material(
          color: Colors.transparent,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ListenableBuilder(
                      listenable: vm,
                      builder: (_, _) =>
                          ServiceMark(widget.service, vm.svc, size: 52),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.service,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            lp.t('svc_title'),
                            style: TextStyle(
                              fontSize: 15,
                              color: Theme.of(context).hintColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                GField(lp.t('svc_domain'), domain, keyboard: TextInputType.url),
                const SizedBox(height: 8),
                Text(
                  lp.t('svc_domain_s'),
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).hintColor,
                  ),
                ),
                if (msg != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        msg!,
                        style: TextStyle(
                          fontSize: 15,
                          color: bad ? kRed : accentFg,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                GButton(lp.t('svc_save'), busy ? null : save),
                if (has) ...[
                  const SizedBox(height: 10),
                  GButton(
                    lp.t('svc_refresh'),
                    busy
                        ? null
                        : () => run(
                            () => vm.fetchIcon(widget.service),
                            lp.t('svc_ok'),
                          ),
                    primary: false,
                  ),
                  const SizedBox(height: 10),
                  GButton(
                    lp.t('svc_remove'),
                    busy
                        ? null
                        : () async {
                            await vm.clearService(widget.service);
                            if (context.mounted) Navigator.of(context).pop();
                          },
                    primary: false,
                    danger: true,
                  ),
                ],
                const SizedBox(height: 10),
                GButton(
                  vm.l.t('close'),
                  () => Navigator.of(context).pop(),
                  primary: false,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
