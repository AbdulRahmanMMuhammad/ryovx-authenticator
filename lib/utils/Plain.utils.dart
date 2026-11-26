import 'dart:convert';

class PlainImport {
  final List<String> uris;
  final int skipped;
  const PlainImport(this.uris, this.skipped);
}

String _uri(
  String type,
  String issuer,
  String name,
  String secret,
  String algo,
  int digits,
  int period,
  int counter,
) {
  final label = Uri.encodeComponent(
    issuer.isEmpty ? name : (name.isEmpty ? issuer : '$issuer:$name'),
  );
  final q = <String, String>{
    'secret': secret.replaceAll(RegExp(r'[\s=-]'), '').toUpperCase(),
    if (issuer.isNotEmpty) 'issuer': issuer,
    'algorithm': algo.toUpperCase().replaceAll('-', ''),
    'digits': '$digits',
    if (type == 'totp') 'period': '$period' else 'counter': '$counter',
  };
  return 'otpauth://$type/$label?${Uri(queryParameters: q).query}';
}

int _i(Object? v, int d) =>
    v is num ? v.toInt() : (int.tryParse('${v ?? ''}') ?? d);

String _s(Object? v) => v is String ? v : '';

PlainImport? parsePlain(String text) {
  final Object? j;
  try {
    j = jsonDecode(text.trim());
  } catch (_) {
    return null;
  }
  final uris = <String>[];
  var skipped = 0;
  void add(
    String type,
    String issuer,
    String name,
    String secret,
    String algo,
    int digits,
    int period,
    int counter,
  ) {
    final t = type.toLowerCase();
    if ((t != 'totp' && t != 'hotp' && t != 'steam') || secret.isEmpty) {
      skipped++;
      return;
    }
    final steam = t == 'steam';
    final u = _uri(
      steam ? 'totp' : t,
      issuer,
      name,
      secret,
      steam || algo.isEmpty ? 'SHA1' : algo,
      steam ? 5 : digits,
      steam ? 30 : period,
      counter,
    );
    uris.add(steam ? '$u&ryovxtype=steam' : u);
  }

  if (j is List) {
    for (final e in j) {
      if (e is! Map) {
        skipped++;
        continue;
      }
      add(
        _s(e['type']).isEmpty ? 'totp' : _s(e['type']),
        _s(e['issuer']),
        _s(e['label']),
        _s(e['secret']),
        _s(e['algorithm']),
        _i(e['digits'], 6),
        _i(e['period'], 30),
        _i(e['counter'], 0),
      );
    }
    return PlainImport(uris, skipped);
  }
  if (j is! Map) return null;
  final db = j['db'];
  if (db is Map && db['entries'] is List) {
    for (final e in db['entries'] as List) {
      if (e is! Map || e['info'] is! Map) {
        skipped++;
        continue;
      }
      final n = e['info'] as Map;
      add(
        _s(e['type']),
        _s(e['issuer']),
        _s(e['name']),
        _s(n['secret']),
        _s(n['algo']),
        _i(n['digits'], 6),
        _i(n['period'], 30),
        _i(n['counter'], 0),
      );
    }
    return PlainImport(uris, skipped);
  }
  if (j['services'] is List) {
    for (final e in j['services'] as List) {
      if (e is! Map) {
        skipped++;
        continue;
      }
      final o = e['otp'] is Map ? e['otp'] as Map : const {};
      add(
        _s(o['tokenType']).isEmpty ? 'totp' : _s(o['tokenType']),
        _s(o['issuer']).isEmpty ? _s(e['name']) : _s(o['issuer']),
        _s(o['account']),
        _s(e['secret']),
        _s(o['algorithm']),
        _i(o['digits'], 6),
        _i(o['period'], 30),
        _i(o['counter'], 0),
      );
    }
    return PlainImport(uris, skipped);
  }
  return null;
}
