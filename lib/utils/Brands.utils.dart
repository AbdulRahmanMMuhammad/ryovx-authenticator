import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'BrandsData.utils.dart';
import 'Vm.utils.dart';

String _norm(String s) =>
    ' ${s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim()} ';

(String, int)? brandFor(String name) {
  final n = _norm(name);
  if (n.trim().isEmpty) return null;
  for (final b in brandData) {
    for (final a in b.$3) {
      final x = _norm(a);
      if (x.trim().length < 2) {
        if (n == x) return (b.$1, b.$2);
      } else if (n.contains(x)) {
        return (b.$1, b.$2);
      }
    }
  }
  return null;
}

Uint8List? _decode(String b64) {
  try {
    return base64Decode(b64);
  } catch (_) {
    return null;
  }
}

class ServiceMark extends StatelessWidget {
  final String name;
  final Map<String, Map<String, String>> svc;
  final double size;
  const ServiceMark(this.name, this.svc, {super.key, this.size = 42});

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(size * .31);
    final rec = svc[Vm.svcKey(name)];
    final logo = rec == null || rec['l']!.isEmpty ? null : _decode(rec['l']!);
    if (logo != null) {
      return ExcludeSemantics(
        child: ClipRRect(
          borderRadius: r,
          child: Image.memory(
            logo,
            width: size,
            height: size,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => _initial(r),
          ),
        ),
      );
    }
    final b = brandFor(name);
    if (b != null) {
      final bg = Color(b.$2);
      final fg = bg.computeLuminance() > .6 ? Colors.black : Colors.white;
      return ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(size * .22),
          decoration: BoxDecoration(
            borderRadius: r,
            color: bg,
            border: Border.all(color: Colors.white24),
          ),
          child: Image.asset(
            'assets/brands/${b.$1}.png',
            color: fg,
            colorBlendMode: BlendMode.srcIn,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) => const SizedBox(),
          ),
        ),
      );
    }
    return _initial(r);
  }

  Widget _initial(BorderRadius r) {
    final t = name.trim();
    final c = t.isEmpty
        ? '?'
        : String.fromCharCode(t.runes.first).toUpperCase();
    final hue = (t.runes.fold<int>(7, (a, b) => (a * 31 + b) & 0xFFFF) % 360)
        .toDouble();
    final col = HSLColor.fromAHSL(1, hue, .45, .38).toColor();
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(borderRadius: r, color: col),
        child: Text(
          c,
          style: TextStyle(
            fontSize: size * .48,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
