import 'dart:async';

import 'package:flutter/foundation.dart' show compute;

class Work {
  static bool inline = false;

  static Future<R> run<T, R>(FutureOr<R> Function(T) f, T a) async =>
      inline ? await f(a) : await compute(f, a);
}
