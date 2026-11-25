import 'package:flutter/widgets.dart';

import '../localization/l10n.dart';
import '../utils/Glass.utils.dart';
import '../utils/Vm.utils.dart';

mixin PageBase {
  Vm get vm;
  String get pageName;

  L get l => vm.l;

  LPage get lp => l.page(pageName);

  Widget page(
    BuildContext context, {
    required String title,
    required List<Widget> children,
    bool back = true,
    Widget? trailing,
  }) {
    return GPage(
      title: title,
      backLabel: back ? l.t('back') : null,
      trailing: trailing,
      children: children,
    );
  }
}

abstract class BasePage extends StatelessWidget with PageBase {
  @override
  final Vm vm;

  const BasePage({super.key, required this.vm});
}

abstract class BaseStatefulPage extends StatefulWidget {
  final Vm vm;

  const BaseStatefulPage({super.key, required this.vm});
}

abstract class BasePageState<T extends BaseStatefulPage> extends State<T>
    with PageBase {
  @override
  Vm get vm => widget.vm;
}
