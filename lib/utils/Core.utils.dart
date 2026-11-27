import 'package:flutter/services.dart';

class Core {
  static const _ch = MethodChannel('ryovx/core');
  static bool demo = false;
  static const _safe = {
    'getPrefs',
    'status',
    'lock',
    'hasImport',
    'cancelImport',
  };

  void setMethodCallHandler(Future<dynamic> Function(MethodCall) h) =>
      _ch.setMethodCallHandler(h);

  Future<Map<String, dynamic>> map(String m, [dynamic a]) async =>
      Map<String, dynamic>.from(await invokeMethod(m, a) as Map);

  Future<dynamic> invokeMethod(String m, [dynamic a]) {
    if (demo && !_safe.contains(m)) {
      return Future.value(<String, dynamic>{'ok': false, 'err': 'demo'});
    }
    return _ch.invokeMethod(m, a);
  }
}
