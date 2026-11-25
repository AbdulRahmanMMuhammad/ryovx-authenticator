import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:showcase_tutorial/showcase_tutorial.dart';

import '../localization/l10n.dart';
import 'Glass.utils.dart';

class Tour {
  static final views = GlobalKey();
  static final plus = GlobalKey();
  static final tags = GlobalKey();
  static final search = GlobalKey();
  static final menu = GlobalKey();
  static final addScan = GlobalKey();
  static final addMode = GlobalKey();
  static final addFields = GlobalKey();
  static final trExport = GlobalKey();
  static final trImport = GlobalKey();
  static final stApp = GlobalKey();
  static final stSec = GlobalKey();

  static Widget scope(Widget Function(BuildContext) b) {
    return ShowCaseWidget(enableAutoScroll: true, builder: Builder(builder: b));
  }

  static Widget help(BuildContext context, L l, List<GlobalKey> keys) {
    return Semantics(
      button: true,
      label: l.page('tour').t('tour_help'),
      child: Press(
        onTap: () => ShowCaseWidget.of(context).startShowCase(keys),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(CupertinoIcons.question_circle, color: accentFg),
        ),
      ),
    );
  }

  static Widget step(
    GlobalKey key,
    LPage lp,
    String id,
    Widget child, {
    ShapeBorder shape = const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(18)),
    ),
  }) {
    return Showcase(
      key: key,
      title: lp.t('${id}_t'),
      description: lp.t('${id}_d'),
      targetShapeBorder: shape,
      tooltipBackgroundColor: accent,
      textColor: Colors.white,
      titleTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
      descTextStyle: const TextStyle(color: Colors.white, fontSize: 15),
      child: child,
    );
  }

  static void start(BuildContext context) {
    ShowCaseWidget.of(context).startShowCase([search, views, tags, plus, menu]);
  }
}
