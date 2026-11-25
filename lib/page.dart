import 'package:flutter_physics/flutter_physics.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'pages/Consent.page.dart';
import 'pages/Home.page.dart';
import 'pages/Lock.page.dart';
import 'pages/Onboarding.page.dart';
import 'utils/Glass.utils.dart';
import 'utils/Legal.utils.dart';
import 'utils/Tour.utils.dart';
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
    } else if (!vm.sessionStarted && !vm.statusKnown) {
      body = const Backdrop(key: ValueKey('boot'), child: SizedBox.expand());
    } else if (!vm.sessionStarted && vm.lockUi) {
      body = lockBody(vm);
    } else if (!vm.sessionStarted) {
      body = const Backdrop(key: ValueKey('boot'), child: SizedBox.expand());
    } else {
      body = KeyedSubtree(
        key: const ValueKey('home'),
        child: Tour.scope(0, (_) => Home(vm: vm)),
      );
    }
    return ASwitcher(
      duration: const Duration(milliseconds: 420),
      physics: Spring.withDamping(
        dampingFraction: 1,
        duration: const Duration(milliseconds: 420),
      ),
      child: body,
    );
  }
}

Widget lockBody(Vm vm) {
  if (vm.noLock && vm.secure && !vm.bootFailed) {
    return const Backdrop(key: ValueKey('boot'), child: SizedBox.expand());
  }
  if (vm.bootFailed && vm.noLock) {
    return Gate(
      key: const ValueKey('bootfail'),
      vm: vm,
      title: vm.l.t('app'),
      body: vm.l.t('err_vault'),
      action: vm.l.t('retry'),
      onTap: vm.retryBoot,
    );
  }
  if (!vm.secure) {
    return Gate(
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
  }
  return vm.pwMode
      ? PwGate(key: const ValueKey('pwlock'), vm: vm)
      : Gate(
          key: const ValueKey('locked'),
          vm: vm,
          title: vm.l.t('lock_title'),
          body: vm.l.t('lock_body'),
          action: vm.l.t('unlock'),
          onTap: vm.unlock,
        );
}

void syncLockOverlay(Vm vm) {
  if (!vm.sessionStarted) return;
  final nav = vm.navKey.currentState;
  if (nav == null) return;
  final need = vm.lockUi;
  if (need && vm.lockRoute == null) {
    final r = PageRouteBuilder<void>(
      settings: const RouteSettings(name: 'LockOverlay'),
      opaque: true,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (_, __, ___) => PopScope(
        canPop: false,
        child: ListenableBuilder(
          listenable: vm,
          builder: (_, __) => lockBody(vm),
        ),
      ),
    );
    vm.lockRoute = r;
    nav.push(r);
  } else if (!need && vm.lockRoute != null) {
    final r = vm.lockRoute!;
    vm.lockRoute = null;
    nav.removeRoute(r);
  }
}
