import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const accent = Color(0xFF087A80);
Color accentFg = const Color(0xFF19E1E1);

bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

class Backdrop extends StatelessWidget {
  final Widget child;
  const Backdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final d = isDark(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: d
              ? const [Color(0xFF000000), Color(0xFF000000), Color(0xFF000000)]
              : const [Color(0xFFE6FAFA), Color(0xFFF1F8F8), Color(0xFFEAF6F5)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -90,
            left: -70,
            child: _blob(
              d ? const Color(0xFF19E1E1) : const Color(0xFF7FE6E6),
              280,
              d,
            ),
          ),
          Positioned(
            bottom: 40,
            right: -90,
            child: _blob(
              d ? const Color(0xFF0A8A90) : const Color(0xFFB8F0EC),
              300,
              d,
            ),
          ),
          Positioned(
            top: 330,
            left: -120,
            child: _blob(
              d ? const Color(0xFF19B5C4) : const Color(0xFFA7E8D8),
              220,
              d,
            ),
          ),
          child,
        ],
      ),
    );
  }

  Widget _blob(Color c, double s, bool d) => IgnorePointer(
    child: Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            c.withValues(alpha: d ? .16 : .55),
            c.withValues(alpha: 0),
          ],
        ),
      ),
    ),
  );
}

class Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  const Glass({
    super.key,
    required this.child,
    this.radius = 26,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final d = isDark(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: d
                  ? [
                      Colors.white.withValues(alpha: .14),
                      Colors.white.withValues(alpha: .05),
                    ]
                  : [
                      Colors.white.withValues(alpha: .78),
                      Colors.white.withValues(alpha: .46),
                    ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: d ? .22 : .85),
              width: .8,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class Press extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLong;
  const Press({super.key, required this.child, this.onTap, this.onLong});

  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => down = true),
      onTapCancel: () => setState(() => down = false),
      onTapUp: (_) => setState(() => down = false),
      onTap: widget.onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              widget.onTap!();
            },
      onLongPress: widget.onLong,
      child: AnimatedScale(
        scale: down ? .965 : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

class GButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool primary;
  final bool danger;
  const GButton(
    this.label,
    this.onTap, {
    super.key,
    this.primary = true,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    final bg = danger ? const Color(0xFFFF453A) : accent;
    return Opacity(
      opacity: on ? 1 : .45,
      child: Press(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            color: primary ? bg : null,
            gradient: primary
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [bg.withValues(alpha: .92), bg],
                  )
                : null,
            border: primary
                ? null
                : Border.all(
                    color: (danger ? bg : accent).withValues(alpha: .6),
                  ),
            boxShadow: primary
                ? [
                    BoxShadow(
                      color: bg.withValues(alpha: .35),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: primary ? Colors.white : (danger ? bg : accentFg),
            ),
          ),
        ),
      ),
    );
  }
}

class Ring extends StatelessWidget {
  final double fraction;
  final bool low;
  final Widget child;
  const Ring({
    super.key,
    required this.fraction,
    required this.low,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final c = low ? const Color(0xFFFF453A) : accentFg;
    final track = isDark(context)
        ? Colors.white.withValues(alpha: .14)
        : Colors.black.withValues(alpha: .08);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: fraction),
      duration: const Duration(milliseconds: 1000),
      curve: Curves.linear,
      builder: (_, v, ch) =>
          CustomPaint(painter: _RingPainter(v, c, track), child: ch),
      child: SizedBox(width: 48, height: 48, child: Center(child: child)),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double v;
  final Color c, track;
  _RingPainter(this.v, this.c, this.track);

  @override
  void paint(Canvas canvas, Size s) {
    final r = Rect.fromLTWH(3, 3, s.width - 6, s.height - 6);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, p..color = track);
    canvas.drawArc(
      r,
      -math.pi / 2,
      math.pi * 2 * v.clamp(0, 1),
      false,
      p..color = c,
    );
  }

  @override
  bool shouldRepaint(_RingPainter o) =>
      o.v != v || o.c != c || o.track != track;
}

class GField extends StatelessWidget {
  final String label;
  final TextEditingController ctrl;
  final bool sensitive;
  final TextInputType? keyboard;
  final int lines;
  const GField(
    this.label,
    this.ctrl, {
    super.key,
    this.sensitive = false,
    this.keyboard,
    this.lines = 1,
  });

  @override
  Widget build(BuildContext context) {
    final d = isDark(context);
    return TextField(
      controller: ctrl,
      obscureText: sensitive && lines == 1,
      enableSuggestions: !sensitive,
      autocorrect: !sensitive,
      enableIMEPersonalizedLearning: !sensitive,
      keyboardType:
          keyboard ??
          (sensitive ? TextInputType.visiblePassword : TextInputType.text),
      minLines: lines,
      maxLines: lines,
      style: const TextStyle(fontSize: 17),
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: d
            ? Colors.white.withValues(alpha: .08)
            : Colors.white.withValues(alpha: .7),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: accent, width: 1.6),
        ),
      ),
    );
  }
}

class Seg extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  const Seg({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final d = isDark(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: d
            ? Colors.white.withValues(alpha: .08)
            : Colors.black.withValues(alpha: .06),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == index,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onChanged(i);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    constraints: const BoxConstraints(minHeight: 44),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      color: i == index
                          ? (d
                                ? Colors.white.withValues(alpha: .2)
                                : Colors.white)
                          : Colors.transparent,
                      boxShadow: i == index && !d
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: .08),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      labels[i],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: i == index
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class GPage extends StatelessWidget {
  final String title;
  final String? backLabel;
  final List<Widget> children;
  final Widget? trailing;
  const GPage({
    super.key,
    required this.title,
    required this.children,
    this.backLabel,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Backdrop(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Row(
                children: [
                  if (backLabel != null)
                    Semantics(
                      button: true,
                      label: backLabel,
                      child: Press(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(
                            CupertinoIcons.back,
                            color: accentFg,
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                  const Spacer(),
                  if (trailing != null) trailing!,
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 18),
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.5,
                    ),
                  ),
                ),
              ),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}
