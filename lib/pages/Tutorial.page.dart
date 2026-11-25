import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'Base.page.dart';
import '../utils/Glass.utils.dart';

class TutorialPage extends BaseStatefulPage {
  final String topic;
  const TutorialPage({super.key, required super.vm, required this.topic});

  @override
  State<TutorialPage> createState() => _TutorialPageState();
}

class _TutorialPageState extends BasePageState<TutorialPage> {
  @override
  String get pageName => 'guide';

  int i = 0;

  @override
  Widget build(BuildContext context) {
    final l = widget.vm.l;
    final steps = l.t('${widget.topic}_b').split('|');
    final last = i == steps.length - 1;
    return GPage(
      title: l.t(widget.topic),
      backLabel: l.t('back'),
      children: [
        Glass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${i + 1} / ${steps.length}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: accentFg,
                ),
              ),
              const SizedBox(height: 10),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Text(
                  steps[i],
                  key: ValueKey(i),
                  style: const TextStyle(fontSize: 19, height: 1.45),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        GButton(
          last ? l.t('done') : l.t('cont'),
          () => last ? Navigator.of(context).pop() : setState(() => i++),
        ),
        if (i > 0) ...[
          const SizedBox(height: 10),
          GButton(l.t('back'), () => setState(() => i--), primary: false),
        ],
      ],
    );
  }
}
