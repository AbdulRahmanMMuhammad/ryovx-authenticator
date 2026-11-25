import 'package:flutter/material.dart';

import '../pages/Base.page.dart';
import 'Glass.utils.dart';
import 'Shared.utils.dart';
import 'LegalData.utils.dart';
import 'Vm.utils.dart';

const legalVersion = 'legal-v2';
List<(String, String, bool)> legalText(String kind, String code) =>
    legalData['$kind-$code'] ?? legalData['$kind-en']!;
List<Widget> legalBody(BuildContext context, Vm vm, String kind) {
  final t = legalText(kind, vm.code);
  final out = <Widget>[];
  for (final e in t) {
    final head = e.$3;
    if (e.$1.isNotEmpty) {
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
    }
    if (e.$2.isNotEmpty) {
      out.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            e.$2,
            style: TextStyle(
              fontSize: 14.5,
              height: 1.45,
              color: Theme.of(context).hintColor,
            ),
          ),
        ),
      );
    }
  }
  return out;
}

class LegalDocPage extends BasePage {
  final String kind;
  const LegalDocPage({super.key, required super.vm, required this.kind});

  @override
  String get pageName => 'legal';

  @override
  Widget build(BuildContext context) {
    return page(
      context,
      title: lp.t(kind == 'eula' ? 'eula_title' : 'privacy_title'),
      children: [
        Glass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: legalBody(context, vm, kind),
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
