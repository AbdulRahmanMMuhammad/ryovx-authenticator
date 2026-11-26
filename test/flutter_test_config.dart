import 'dart:async';

import 'package:ryovx_auth/utils/Work.utils.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  Work.inline = true;
  await testMain();
}
