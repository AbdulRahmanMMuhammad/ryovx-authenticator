import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'Glass.utils.dart';
import 'Work.utils.dart';

const kSplashSpeed = 1.0;

class SplashMotion {
  final bool ink;
  final double t0, dur, width;
  final Color color;
  final String ease;
  final List<Offset> pts;
  final List<double> cum;

  SplashMotion(
    this.ink,
    this.t0,
    this.dur,
    this.width,
    this.color,
    this.ease,
    this.pts,
    this.cum,
  );

  double get length => cum.last;

  late final Path full = _build(pts.length - 1);

  late final Paint paint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  Path _build(int to) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var k = 1; k <= to; k++) {
      path.lineTo(pts[k].dx, pts[k].dy);
    }
    return path;
  }

  Path upTo(int i) => i >= pts.length - 1 ? full : _build(i);

  double frac(double t) {
    final x = ((t - t0) / dur).clamp(0.0, 1.0);
    return switch (ease) {
      'smooth' => x * x * (3 - 2 * x),
      'out' => 1 - math.pow(1 - x, 3).toDouble(),
      _ => x,
    };
  }

  int idx(double f) {
    final d = f * length;
    var lo = 0, hi = cum.length - 1;
    while (lo < hi) {
      final m = (lo + hi) >> 1;
      if (cum[m] < d) {
        lo = m + 1;
      } else {
        hi = m;
      }
    }
    return lo;
  }
}

Color _rgb(List c) => Color.fromARGB(
  255,
  (c[0] as num).toInt(),
  (c[1] as num).toInt(),
  (c[2] as num).toInt(),
);

Map<String, dynamic> _decodeMap(String raw) =>
    jsonDecode(raw) as Map<String, dynamic>;

class SplashData {
  final Size size;
  final Color bg, turq;
  final Map<String, dynamic> ring, timeline, body;
  final List<SplashMotion> motions;
  final List<Offset> hist;

  SplashData(
    this.size,
    this.bg,
    this.turq,
    this.ring,
    this.timeline,
    this.body,
    this.motions,
    this.hist,
  );

  static const histRate = 240.0;

  ui.Picture? _done;
  int _doneN = 0;

  ui.Picture inkDone(int n) {
    if (_done != null && n == _doneN) return _done!;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    var from = 0;
    if (_done != null && n > _doneN) {
      c.drawPicture(_done!);
      from = _doneN;
    }
    for (var k = from; k < n; k++) {
      final m = motions[k];
      if (m.ink) c.drawPath(m.full, m.paint);
    }
    _done = rec.endRecording();
    _doneN = n;
    return _done!;
  }

  List<Offset> trail(double t, double len) {
    final i = math.min(hist.length - 1, (t * histRate).floor());
    final pts = <Offset>[hist[i]];
    var acc = 0.0;
    var j = i;
    while (j > 0 && acc < len) {
      j--;
      final q = hist[j];
      final dd = (q - pts.last).distance;
      if (dd < 0.8) continue;
      acc += dd;
      pts.add(q);
    }
    if (acc < len) pts.add(pts.last - Offset(0, len - acc));
    return pts;
  }

  double get end => (timeline['end'] as num).toDouble();

  static Future<SplashData> load([AssetBundle? b]) async {
    final raw = await (b ?? rootBundle).loadString(
      'assets/splash/handwriting.json',
    );
    return parse(await Work.run(_decodeMap, raw));
  }

  static SplashData parse(Map<String, dynamic> d) {
    final ab = d['canvas'] as List;
    final ms = <SplashMotion>[];
    final raw = d['motions'] as List;
    final lead = (raw.firstWhere((m) => m['kind'] == 'ink')['t0'] as num)
        .toDouble();
    for (final m in raw) {
      if (m['kind'] != 'ink' && (m['t0'] as num).toDouble() < lead) continue;
      final pts = [
        for (final p in m['pts'] as List)
          Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()),
      ];
      final cum = <double>[0];
      for (var i = 1; i < pts.length; i++) {
        cum.add(cum.last + (pts[i] - pts[i - 1]).distance);
      }
      ms.add(
        SplashMotion(
          m['kind'] == 'ink',
          (m['t0'] as num).toDouble() - lead,
          (m['dur'] as num).toDouble(),
          (m['width'] as num).toDouble(),
          _rgb(m['color'] as List),
          m['ease'] as String,
          pts,
          cum,
        ),
      );
    }
    return SplashData(
      Size((ab[0] as num).toDouble(), (ab[1] as num).toDouble()),
      _rgb(d['bg'] as List),
      _rgb(d['turquoise'] as List),
      {...Map<String, dynamic>.from(d['ring'] as Map), 'star': d['stars']},
      {
        for (final e in (d['timeline'] as Map).entries)
          e.key as String: e.key.toString().endsWith('_t0')
              ? (e.value as num).toDouble() - lead
              : e.value,
        'end': (d['end'] as num).toDouble() - lead,
      },
      {
        ...Map<String, dynamic>.from(d['body'] as Map),
        'sub_t0': ((d['body'] as Map)['sub_t0'] as num).toDouble() - lead,
      },
      ms,
      [
        for (final h in (d['pen_history_240hz'] as List).skip(
          (lead * histRate).round(),
        ))
          Offset((h[1] as num).toDouble(), (h[2] as num).toDouble()),
      ],
    );
  }
}

class SplashPainter extends CustomPainter {
  final SplashData data;
  final double t;
  final bool final_;
  final Color bg, ink;

  SplashPainter(
    this.data,
    this.t, {
    this.final_ = false,
    this.bg = const Color(0xFF000000),
    this.ink = Colors.white,
  });

  static double _spring(double tau, double z, double w) =>
      math.exp(-z * w * tau) * math.cos(w * math.sqrt(1 - z * z) * tau);

  double _r(String k) => (data.ring[k] as num).toDouble();

  static double _easeOut(double x) {
    final c = x.clamp(0.0, 1.0);
    return 1 - math.pow(1 - c, 3).toDouble();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final sc = math.min(
      size.width / data.size.width,
      size.height / data.size.height,
    );
    canvas.save();
    canvas.translate(
      (size.width - data.size.width * sc) / 2,
      (size.height - data.size.height * sc) / 2,
    );
    canvas.scale(sc);
    final tt = final_ ? data.end : t;
    _ink(canvas, tt);
    _pen(canvas, tt);
    _ring(canvas, tt);
    canvas.restore();
  }

  void _ink(Canvas canvas, double t) {
    var n = 0;
    while (n < data.motions.length &&
        t >= data.motions[n].t0 + data.motions[n].dur) {
      n++;
    }
    if (n > 0) canvas.drawPicture(data.inkDone(n));
    for (var k = n; k < data.motions.length; k++) {
      final m = data.motions[k];
      if (t < m.t0) break;
      if (!m.ink) continue;
      final i = m.idx(m.frac(t));
      if (i == 0) {
        canvas.drawCircle(m.pts.first, m.width / 2, Paint()..color = m.color);
        continue;
      }
      canvas.drawPath(m.upTo(i), m.paint);
    }
  }

  double _b(String k) => (data.body[k] as num).toDouble();
  double _bl(String k, int i) => ((data.body[k] as List)[i] as num).toDouble();
  double _tl(String k) => (data.timeline[k] as num).toDouble();

  void _pen(Canvas canvas, double t) {
    final spin0 = _tl('spin_t0');
    if (t >= spin0) return;
    final fly0 = _tl('fly_t0');
    final flyDur = _tl('fly_dur');
    final sub0 = _b('sub_t0');
    final minS = _b('sub_scale');
    final bs = t < fly0
        ? 1 - (1 - minS) * ((t - (sub0 - 0.25)) / 0.25).clamp(0.0, 1.0)
        : 1 - (1 - minS) * (1 - (t - fly0) / 0.2).clamp(0.0, 1.0);
    var fl = 1.0;
    final fs = fly0 + flyDur * 0.72;
    if (t > fs) fl = math.max(0.0, 1 - (t - fs) / (flyDur * 0.28 + 0.02));
    final body = data.trail(t, _b('length') * bs * (0.35 + 0.65 * fl));
    if (body.length < 2) return;
    final f = body.first;
    final bk = body[math.min(body.length - 1, 6)];
    final ang = math.atan2(f.dy - bk.dy, f.dx - bk.dx);
    final u = Offset(math.cos(ang), math.sin(ang));
    final hl = _bl('head', 0) * bs, hw = _bl('head', 1) * bs;
    final base = f - u * 6;
    final tip = f + u * (hl - 6);
    final pn = Offset(-u.dy, u.dx);
    final tri = [tip, base + pn * (hw / 2), base - pn * (hw / 2)];
    final shaft = Path()..moveTo(body.first.dx, body.first.dy);
    for (final p in body.skip(1)) {
      shaft.lineTo(p.dx, p.dy);
    }
    for (final (w, c) in [
      (_bl('shaft', 0) * bs, bg),
      (_bl('shaft', 1) * bs, ink),
    ]) {
      canvas.drawPath(
        shaft,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..isAntiAlias = true,
      );
    }
    final tp = Path()..addPolygon(tri, true);
    canvas.drawPath(
      tp,
      Paint()
        ..color = bg
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7 * bs
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(tp, Paint()..color = bg);
    final c = Offset(
      (tri[0].dx + tri[1].dx + tri[2].dx) / 3,
      (tri[0].dy + tri[1].dy + tri[2].dy) / 3,
    );
    canvas.drawPath(
      Path()..addPolygon([for (final p in tri) c + (p - c) * .8], true),
      Paint()..color = ink,
    );
  }

  void _ring(Canvas canvas, double t) {
    final spin0 = (data.timeline['spin_t0'] as num).toDouble();
    final spinDur = (data.timeline['spin_dur'] as num).toDouble();
    final star0 = (data.timeline['star_t0'] as num).toDouble();
    final turns = _r('turns');
    if (t < spin0 - 0.02) return;
    final cx = _r('cx'), cy = _r('cy');
    final radius = _r('radius'), stroke = _r('stroke');
    final sweep = _r('sweep');
    final start = _r('a_start');
    final u = math.max(0.0, (t - spin0) / spinDur);
    final scale = 0.18 + (1 - 0.18) * _easeOut(u * 1.1);
    final grow = _easeOut(math.min(1.0, u * 1.15));
    var off = u < 1 ? -turns * 2 * math.pi * (1 - _easeOut(u)) : 0.0;
    if (t >= spin0 + spinDur) {
      final sp = data.ring['spring'] as Map;
      off =
          0.30 *
          _spring(
            t - (spin0 + spinDur),
            (sp['z'] as num).toDouble(),
            (sp['w'] as num).toDouble(),
          );
    }
    final ci = t >= star0 ? _easeOut((t - star0) / 0.3) : 0.0;
    final col = Color.lerp(ink, data.turq, ci)!;
    final r = radius * scale, sw = stroke * scale;
    final aEnd = start + sweep * grow;
    if (grow <= 0.01) return;
    final rot = off;
    Offset tr(double a, double rr) {
      final x = rr * math.cos(a * math.pi / 180);
      final y = rr * math.sin(a * math.pi / 180);
      return Offset(
        cx + x * math.cos(rot) - y * math.sin(rot),
        cy + x * math.sin(rot) + y * math.cos(rot),
      );
    }

    final n = math.max(2, (90 * grow).toInt());
    final path = Path();
    for (var q = 0; q <= n; q++) {
      final p = tr(start + (aEnd - start) * q / n, r);
      q == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = col
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );
    final e = tr(aEnd, r);
    final tang = (aEnd + 90) * math.pi / 180 + rot;
    final hd = Offset(math.cos(tang), math.sin(tang));
    final hl = 24 * scale, hw = 22 * scale;
    final tip = e + hd * (hl * .62);
    final bk = e - hd * (hl * .38);
    final pn = Offset(-hd.dy, hd.dx);
    canvas.drawPath(
      Path()..addPolygon([tip, bk + pn * (hw / 2), bk - pn * (hw / 2)], true),
      Paint()..color = col,
    );
    final sc = data.ring['star'] as Map;
    final cnt = (sc['count'] as num).toInt();
    final gap = (sc['dx'] as num).toDouble();
    final sr = (sc['radius'] as num).toDouble();
    final stg = (sc['stagger'] as num).toDouble();
    final pop = (sc['pop'] as num).toDouble();
    for (var s = 0; s < cnt; s++) {
      final ts = star0 + s * stg;
      if (t < ts) continue;
      final x = (t - ts) / pop;
      final k = x < 1.5
          ? math.max(0.0, 1 - math.exp(-6 * x) * math.cos(14 * x))
          : 1.0;
      canvas.drawPath(
        _star(Offset(cx + (s - (cnt - 1) / 2) * gap, cy + 3), sr * k),
        Paint()..color = col,
      );
    }
  }

  Path _star(Offset c, double r) {
    final pts = <Offset>[
      for (var i = 0; i < 10; i++)
        c +
            Offset(
                  math.cos((-90 + i * 36) * math.pi / 180),
                  math.sin((-90 + i * 36) * math.pi / 180),
                ) *
                (i.isEven ? r : r * .45),
    ];
    return Path()..addPolygon(pts, true);
  }

  @override
  bool shouldRepaint(SplashPainter old) =>
      old.t != t || old.final_ != final_ || old.bg != bg;
}

class RyovxSplash extends StatefulWidget {
  final SplashData data;
  final bool animate;
  final VoidCallback onDone;
  final double speed;

  const RyovxSplash({
    super.key,
    required this.data,
    required this.animate,
    required this.onDone,
    this.speed = kSplashSpeed,
  });

  @override
  State<RyovxSplash> createState() => _RyovxSplashState();
}

class _RyovxSplashState extends State<RyovxSplash>
    with TickerProviderStateMixin {
  late final AnimationController _c;
  late final AnimationController _f;

  @override
  void initState() {
    super.initState();
    final total = widget.data.end / widget.speed;
    _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (total * 1000).round()),
    );
    _f = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      value: 1,
    );
    if (widget.animate) {
      _c.forward().whenComplete(_finish);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 600), _finish);
      });
    }
  }

  void _finish() {
    if (!mounted) return;
    _f.reverse().whenComplete(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    _f.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = !widget.animate || MediaQuery.disableAnimationsOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = dark ? const Color(0xFF000000) : const Color(0xFFF1F8F8);
    final ink = dark ? Colors.white : const Color(0xFF087A80);
    Widget paint = RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => CustomPaint(
          size: Size.infinite,
          painter: SplashPainter(
            widget.data,
            _c.value * widget.data.end,
            final_: still,
            bg: bg,
            ink: ink,
          ),
        ),
      ),
    );
    if (!dark) {
      paint = ColorFiltered(
        colorFilter: const ColorFilter.mode(
          Color(0xFF087A80),
          BlendMode.srcATop,
        ),
        child: paint,
      );
    }
    return FadeTransition(
      opacity: CurvedAnimation(parent: _f, curve: Curves.easeInOut),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Backdrop(child: SizedBox.expand()),
          paint,
        ],
      ),
    );
  }
}
