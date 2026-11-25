import 'package:flutter/material.dart';

import 'glass.dart';
import 'legal_data.dart';
import 'vm.dart';

const legalVersion = 'eula-v1';

List<(String, String, bool)> legalText(String code) =>
    legalData[code] ?? legalData['en']!;

List<Widget> legalBody(BuildContext context, Vm vm) {
  final t = legalText(vm.code);
  final out = <Widget>[];
  for (final e in t) {
    final head = e.$3;
    out.add(
      Padding(
        padding: EdgeInsets.only(top: head ? 18 : 10, bottom: 4),
        child: Text(
          e.$1,
          style: TextStyle(
            fontSize: head ? 22 : 16,
            fontWeight: head ? FontWeight.w800 : FontWeight.w700,
            color: head ? accentFg : null,
          ),
        ),
      ),
    );
    if (e.$2.isNotEmpty) {
      out.add(
        Text(
          e.$2,
          style: TextStyle(
            fontSize: 14.5,
            height: 1.45,
            color: Theme.of(context).hintColor,
          ),
        ),
      );
    }
  }
  return out;
}

class LegalPage extends StatelessWidget {
  final Vm vm;
  const LegalPage({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    final l = vm.l;
    return GPage(
      title: l.t('legal_title'),
      backLabel: l.t('back'),
      children: [
        Glass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: legalBody(context, vm),
          ),
        ),
      ],
    );
  }
}

class ConsentGate extends StatefulWidget {
  final Vm vm;
  const ConsentGate({super.key, required this.vm});

  @override
  State<ConsentGate> createState() => _ConsentGateState();
}

class _ConsentGateState extends State<ConsentGate> {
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
                Expanded(
                  child: Glass(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: legalBody(context, vm),
                      ),
                    ),
                  ),
                ),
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
