import 'package:flutter/material.dart';

import 'Base.page.dart';
import '../utils/Glass.utils.dart';
import '../utils/Legal.utils.dart';

class ConsentGate extends BaseStatefulPage {
  const ConsentGate({super.key, required super.vm});

  @override
  State<ConsentGate> createState() => _ConsentGateState();
}

class _ConsentGateState extends BasePageState<ConsentGate> {
  @override
  String get pageName => 'common';

  bool agreed = false;

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final l = vm.l;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Backdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              children: [
                Text(
                  l.t('ob_legal_title'),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                LegalAccept(
                  vm: vm,
                  onChanged: (v) => setState(() => agreed = v),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GButton(
                    l.t('cont'),
                    agreed ? () => vm.setPref('consent', legalVersion) : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
