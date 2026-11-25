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
            padding: const EdgeInsets.all(20),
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
                const Spacer(),
                legalLinks(context, vm),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: agreed,
                  activeColor: accent,
                  title: Text(l.t('ob_agree')),
                  onChanged: (v) => setState(() => agreed = v == true),
                ),
                GButton(
                  l.t('cont'),
                  agreed ? () => vm.setPref('consent', legalVersion) : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
