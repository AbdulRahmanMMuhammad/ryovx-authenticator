import 'dart:convert';

String prettyService(String raw) {
  var v = raw.trim();
  if (v.isEmpty) return v;
  if (!v.contains(' ') && !v.contains('@') && v.contains('.')) {
    var h = v.replaceFirst(RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://'), '');
    h = h.split(RegExp(r'[/?#:]')).first;
    final parts = h.split('.').where((e) => e.isNotEmpty).toList();
    if (parts.length >= 2) {
      const second = {'co', 'com', 'org', 'net', 'gov', 'edu', 'ac'};
      var i = parts.length - 2;
      if (i > 0 && second.contains(parts[i]) && parts.last.length == 2) i--;
      v = parts[i];
    }
  }
  return v[0].toUpperCase() + v.substring(1);
}

Map<String, Map<String, String>> decodeSvc(String raw) {
  final out = <String, Map<String, String>>{};
  try {
    final d = jsonDecode(raw.isEmpty ? '{}' : raw);
    if (d is Map) {
      for (final e in d.entries) {
        final v = e.value;
        if (v is Map && (v['n'] as String?)?.isNotEmpty == true) {
          out[e.key as String] = {
            'n': v['n'] as String,
            'd': (v['d'] as String?) ?? '',
            'l': (v['l'] as String?) ?? '',
            'w': (v['w'] as String?) ?? '',
            't': (v['t'] as String?) ?? '',
          };
        }
      }
    }
  } catch (_) {}
  return out;
}

String encodeSvc(Map<String, Map<String, String>> m) => jsonEncode(m);
