import 'package:flutter/material.dart';

import '../utils/Glass.utils.dart';
import '../utils/Shared.utils.dart';
import '../utils/Vm.utils.dart';
import 'Base.page.dart';

class AutofillCard extends StatefulWidget {
  final Vm vm;
  const AutofillCard({super.key, required this.vm});

  @override
  State<AutofillCard> createState() => _AutofillCardState();
}

class _AutofillCardState extends State<AutofillCard>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.vm.refreshAutofill();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) widget.vm.refreshAutofill();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final l = vm.l;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Glass(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.t('af_t'),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            hintText(
              context,
              vm.autofillOn ? l.t('af_on') : l.t('af_off'),
              size: 13,
            ),
            const SizedBox(height: 8),
            hintText(context, l.t('af_how'), size: 13),
            const SizedBox(height: 12),
            vm.autofillOn
                ? GButton(l.t('af_off_btn'), vm.turnOffA11y, primary: false)
                : GButton(
                    l.t('af_btn'),
                    () => push(context, A11yDisclosurePage(vm: vm)),
                    primary: false,
                  ),
          ],
        ),
      ),
    );
  }
}

class A11yDisclosurePage extends BaseStatefulPage {
  const A11yDisclosurePage({super.key, required super.vm});

  @override
  State<A11yDisclosurePage> createState() => _A11yDisclosurePageState();
}

class _A11yDisclosurePageState extends BasePageState<A11yDisclosurePage> {
  @override
  String get pageName => 'account';

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final l = vm.l;
    return GPage(
      title: l.t('af_dis_t'),
      backLabel: l.t('back'),
      children: [
        Text(
          l.t('af_dis_body'),
          style: const TextStyle(fontSize: 16, height: 1.5),
        ),
        const SizedBox(height: 24),
        GButton(l.t('af_dis_ok'), () async {
          await vm.openAutofillSetup();
          if (context.mounted) Navigator.of(context).maybePop();
        }),
      ],
    );
  }
}
