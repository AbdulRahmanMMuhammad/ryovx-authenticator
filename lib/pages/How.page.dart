import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'Onboarding.page.dart';
import 'Tutorial.page.dart';
import 'Base.page.dart';
import '../utils/Glass.utils.dart';
import '../utils/Shared.utils.dart';

class HowPage extends BasePage {
  const HowPage({super.key, required super.vm});

  @override
  String get pageName => 'guide';

  @override
  Widget build(BuildContext context) {
    final l = vm.l;
    const topics = [
      ('tu_add', CupertinoIcons.qrcode_viewfinder),
      ('tu_use', CupertinoIcons.hand_point_right),
      ('tu_move', CupertinoIcons.arrow_right_arrow_left),
      ('tu_lock', CupertinoIcons.lock_shield_fill),
    ];
    return GPage(
      title: l.t('how_title'),
      backLabel: l.t('back'),
      children: [
        GButton(l.page('tour').t('tour_start'), () {
          Navigator.of(context).popUntil((r) => r.isFirst);
          vm.requestTour();
        }),
        const SizedBox(height: 12),
        featureList(context, vm),
        const SizedBox(height: 6),
        Text(
          l.t('tu_title'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        for (final t in topics)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Press(
              onTap: () => push(context, TutorialPage(vm: vm, topic: t.$1)),
              child: Glass(
                child: Row(
                  children: [
                    Icon(t.$2, color: accentFg, size: 26),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        l.t(t.$1),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(
                      CupertinoIcons.chevron_forward,
                      size: 16,
                      color: Theme.of(context).hintColor,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
