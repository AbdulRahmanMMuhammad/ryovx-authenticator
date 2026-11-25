import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:showcase_tutorial/showcase_tutorial.dart';

import 'pages/Consent.page.dart';
import 'pages/Home.page.dart';
import 'pages/Lock.page.dart';
import 'pages/Onboarding.page.dart';
import 'utils/Glass.utils.dart';
import 'utils/Legal.utils.dart';
import 'utils/Vm.utils.dart';

class Root extends StatelessWidget {
  final Vm vm;
  const Root(this.vm, {super.key});

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (!vm.ready) {
      body = const Backdrop(key: ValueKey('boot'), child: SizedBox.expand());
    } else if (vm.onboarded != 'yes') {
      body = Onboarding(key: const ValueKey('onboarding'), vm: vm);
    } else if (vm.consent != legalVersion) {
      body = ConsentGate(key: const ValueKey('consent'), vm: vm);
    } else if (!vm.secure) {
      body = Gate(
        key: const ValueKey('nolock'),
        vm: vm,
        title: vm.l.t('nolock_title'),
        body: vm.l.t('nolock_body'),
        action: vm.l.t('retry'),
        onTap: vm.unlock,
        extra: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GButton(vm.l.t('nolock_go'), vm.chooseNone, primary: false),
            const SizedBox(height: 10),
            EraseButton(vm: vm),
          ],
        ),
      );
    } else if (vm.locked) {
      body = vm.pwMode
          ? PwGate(key: const ValueKey('pwlock'), vm: vm)
          : Gate(
              key: const ValueKey('locked'),
              vm: vm,
              title: vm.l.t('lock_title'),
              body: vm.l.t('lock_body'),
              action: vm.l.t('unlock'),
              onTap: vm.unlock,
            );
    } else {
      body = ShowCaseWidget(
        key: const ValueKey('home'),
        enableAutoScroll: true,
        builder: Builder(builder: (_) => Home(vm: vm)),
      );
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      switchInCurve: Curves.easeOutCubic,
      child: body,
    );
  }
}
