import 'package:flutter_test/flutter_test.dart';

import 'flow_test.dart' as ft;

void main() {
  testWidgets('home meets label and tap target guidelines', (t) async {
    final h = t.ensureSemantics();
    await ft.boot(t, setup: (f) => f.prefs['lock'] = 'none');
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await ft.end(t);
    h.dispose();
  });
}
