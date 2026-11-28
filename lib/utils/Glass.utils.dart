import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'dart:math' as math;

const accent = Color(0xFF087A80);
Color accentFg = const Color(0xFF19E1E1);

bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

Color fgOf(BuildContext c) => isDark(c) ? const Color(0xFF19E1E1) : accent;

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
  final bool solid;

  /// Shader tier for the surface. The package documents [GlassQuality.standard] as
  /// the right tier inside scrollable lists; cards in the account list use it
  /// because several live surfaces on screen at once are what costs frames.
  final GlassQuality? quality;
  const Glass({
    super.key,
    required this.child,
    this.radius = 26,
    this.padding = const EdgeInsets.all(16),
    this.solid = false,
    this.quality,
  });

  @override
  Widget build(BuildContext context) {
    return GlassContainer.card(
      quality: quality,
      padding: padding,
      shape: LiquidRoundedSuperellipse(borderRadius: radius),
      surfaceStyle: solid ? GlassSurfaceStyle.solid : GlassSurfaceStyle.glass,
      child: child,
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
        scale: down && !MediaQuery.disableAnimationsOf(context) ? .96 : 1,
        duration: const Duration(milliseconds: 90),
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
    final bg = danger ? const Color(0xFFFF453A) : accent;
    return GlassButton.custom(
      onTap: onTap ?? () {},
      enabled: onTap != null,
      height: 48,
      shape: const LiquidRoundedSuperellipse(borderRadius: 26),
      tintColor: primary ? bg.withValues(alpha: .85) : null,
      style: primary ? GlassButtonStyle.filled : GlassButtonStyle.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: primary ? Colors.white : (danger ? bg : accentFg),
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

TextStyle _fieldFont(BuildContext context) {
  final s = Theme.of(context).textTheme.bodyLarge;
  return TextStyle(
    fontFamily: s?.fontFamily,
    fontFamilyFallback: s?.fontFamilyFallback,
  );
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
    return Semantics(
      label: label,
      textField: true,
      child: GlassTextField(
        controller: ctrl,
        placeholder: label,
        obscureText: sensitive && lines == 1,
        enableSuggestions: !sensitive,
        autocorrect: !sensitive,
        keyboardType:
            keyboard ??
            (sensitive ? TextInputType.visiblePassword : TextInputType.text),
        minLines: lines,
        maxLines: lines,
        textStyle: _fieldFont(context),
        placeholderStyle: _fieldFont(context),
        surfaceStyle: GlassSurfaceStyle.solid,
      ),
    );
  }
}

class Seg extends StatelessWidget {
  final List<String> labels;
  final List<String>? semantic;
  final int index;
  final ValueChanged<int> onChanged;
  const Seg({
    super.key,
    required this.labels,
    this.semantic,
    required this.index,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(14) > 17) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < labels.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
              child: Semantics(
                button: true,
                selected: i == index,
                label: semantic?[i] ?? labels[i],
                excludeSemantics: true,
                child: Press(
                  onTap: () => onChanged(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: i == index
                          ? accent.withValues(alpha: .85)
                          : Theme.of(context).hintColor.withValues(alpha: .12),
                    ),
                    child: Text(
                      labels[i],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: i == index ? Colors.white : null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    }
    final base = Theme.of(context).textTheme.bodyMedium;
    final style = TextStyle(
      fontFamily: base?.fontFamily,
      fontFamilyFallback: base?.fontFamilyFallback,
    );
    return GlassSegmentedControl(
      height: 44,
      selectedTextStyle: style,
      unselectedTextStyle: style,
      segments: [
        for (var i = 0; i < labels.length; i++)
          GlassSegment(label: labels[i], semanticLabel: semantic?[i]),
      ],
      selectedIndex: index,
      onSegmentSelected: onChanged,
    );
  }
}

class GPage extends StatelessWidget {
  final String title;
  final String? backLabel;
  final List<Widget> children;
  final Widget? trailing;
  final ScrollController? controller;
  const GPage({
    super.key,
    this.controller,
    required this.title,
    required this.children,
    this.backLabel,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      background: const Backdrop(child: SizedBox.expand()),
      appBar: GlassAppBar(
        leading: backLabel == null
            ? null
            : GlassIconButton(
                icon: Icon(CupertinoIcons.back, color: accentFg),
                semanticLabel: backLabel,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
        actions: trailing == null ? null : [trailing!],
      ),
      body: SafeArea(
        child: ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 56, 20, 28),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 18),
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 30,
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
    );
  }
}
