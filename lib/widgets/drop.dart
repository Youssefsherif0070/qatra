import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Teardrop outline that fits [size]. Shared by the gauge, glucose drop and mascot.
Path dropPath(Size size) {
  final w = size.width, h = size.height;
  final cx = w / 2, r = w * 0.46, cy = h - r - h * 0.02;
  return Path()
    ..moveTo(cx, h * 0.02)
    ..cubicTo(cx + r * 0.3, h * 0.22, cx + r, cy - r * 0.95, cx + r, cy)
    ..arcToPoint(Offset(cx - r, cy), radius: Radius.circular(r))
    ..cubicTo(cx - r, cy - r * 0.95, cx - r * 0.3, h * 0.22, cx, h * 0.02)
    ..close();
}

class _DropPainter extends CustomPainter {
  final double fill; // 0..1
  final double phase;
  final Color water, back, rim;
  _DropPainter(this.fill, this.phase, this.water, this.back, this.rim);
  @override
  void paint(Canvas c, Size s) {
    final path = dropPath(s);
    c.drawPath(path, Paint()..color = back);
    if (fill > 0) {
      c.save();
      c.clipPath(path);
      final top = s.height * (1 - fill.clamp(0, 1));
      final amp = fill >= 1 ? 0.0 : s.height * 0.018;
      final wave = Path()..moveTo(0, s.height);
      for (var x = 0.0; x <= s.width; x += 2) {
        wave.lineTo(
          x,
          top + math.sin((x / s.width * 2 * math.pi) + phase) * amp,
        );
      }
      wave
        ..lineTo(s.width, s.height)
        ..close();
      c.drawPath(wave, Paint()..color = water);
      c.restore();
    }
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = rim,
    );
  }

  @override
  bool shouldRepaint(_DropPainter o) =>
      o.fill != fill || o.phase != phase || o.water != water || o.back != back;
}

/// Water-drop gauge: fills with [value]/[total]. The wave runs for a few seconds
/// then rests; it does not run at all when the system asks for no animations.
class DropGauge extends StatefulWidget {
  final int value, total;
  final double size;
  final Color water, back, rim, textColor;
  final String semantics;
  const DropGauge({
    super.key,
    required this.value,
    required this.total,
    required this.semantics,
    this.size = 132,
    this.water = const Color(0xFF4FD1A5),
    this.back = const Color(0x22FFFFFF),
    this.rim = const Color(0x66FFFFFF),
    this.textColor = Colors.white,
  });
  @override
  State<DropGauge> createState() => _DropGaugeState();
}

class _DropGaugeState extends State<DropGauge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      if (!MediaQuery.disableAnimationsOf(context)) {
        _c.repeat();
        Future.delayed(const Duration(seconds: 5), () {
          if (mounted) _c.stop();
        });
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frac = widget.total == 0 ? 0.0 : widget.value / widget.total;
    final h = widget.size * 1.22;
    return Semantics(
      label: widget.semantics,
      container: true,
      excludeSemantics: true,
      child: SizedBox(
        width: widget.size,
        height: h,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: frac),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (_, f, _) => AnimatedBuilder(
            animation: _c,
            builder: (_, _) => CustomPaint(
              painter: _DropPainter(
                f,
                _c.value * 2 * math.pi,
                widget.water,
                widget.back,
                widget.rim,
              ),
              child: Center(
                child: Padding(
                  padding: EdgeInsets.only(top: h * 0.22),
                  child: Text(
                    '${widget.value}/${widget.total}',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: widget.size * 0.3,
                      fontWeight: FontWeight.w700,
                      color: widget.textColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Last glucose reading inside a drop. [tone] comes from the user's own target
/// range only; null = neutral.
class GlucoseDrop extends StatelessWidget {
  final String value, unit;
  final Color? tone;
  final double size;
  const GlucoseDrop({
    super.key,
    required this.value,
    required this.unit,
    this.tone,
    this.size = 84,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = tone ?? cs.primary;
    final h = size * 1.22;
    return SizedBox(
      width: size,
      height: h,
      child: CustomPaint(
        painter: _DropPainter(
          1,
          0,
          c.withValues(alpha: 0.16),
          Colors.transparent,
          c,
        ),
        child: Center(
          child: Padding(
            padding: EdgeInsets.only(top: h * 0.2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: size * 0.3,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                    height: 1,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  unit,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: size * 0.13,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum MascotMood { sleepy, happy, caring, worried }

/// Qatra mascot: a drop with a simple face.
class QatraMascot extends StatelessWidget {
  final MascotMood mood;
  final double size;
  final Color? color;
  const QatraMascot({
    super.key,
    this.mood = MascotMood.happy,
    this.size = 72,
    this.color,
  });
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size * 1.22,
        child: CustomPaint(painter: _MascotPainter(mood, c)),
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  final MascotMood mood;
  final Color color;
  _MascotPainter(this.mood, this.color);
  @override
  void paint(Canvas c, Size s) {
    c.drawPath(dropPath(s), Paint()..color = color);
    c.drawCircle(
      Offset(s.width * 0.33, s.height * 0.5),
      s.width * 0.06,
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );
    final ink = Paint()
      ..color = const Color(0xFF0B3D3A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.width * 0.04
      ..strokeCap = StrokeCap.round;
    final fillInk = Paint()..color = const Color(0xFF0B3D3A);
    final ey = s.height * 0.62;
    final lx = s.width * 0.36, rx = s.width * 0.64;
    final er = s.width * 0.045;
    switch (mood) {
      case MascotMood.sleepy:
        for (final x in [lx, rx]) {
          c.drawArc(
            Rect.fromCenter(
              center: Offset(x, ey),
              width: er * 3,
              height: er * 2,
            ),
            0,
            math.pi,
            false,
            ink,
          );
        }
      case MascotMood.happy:
        for (final x in [lx, rx]) {
          c.drawArc(
            Rect.fromCenter(
              center: Offset(x, ey + er),
              width: er * 3,
              height: er * 3,
            ),
            math.pi,
            math.pi,
            false,
            ink,
          );
        }
      case MascotMood.caring || MascotMood.worried:
        c.drawCircle(Offset(lx, ey), er, fillInk);
        c.drawCircle(Offset(rx, ey), er, fillInk);
    }
    final my = s.height * 0.76;
    final mw = s.width * 0.14;
    final m = Path();
    switch (mood) {
      case MascotMood.sleepy:
        m.moveTo(s.width / 2 - mw / 2, my);
        m.lineTo(s.width / 2 + mw / 2, my);
      case MascotMood.happy:
        m.moveTo(s.width / 2 - mw, my - er);
        m.quadraticBezierTo(
          s.width / 2,
          my + er * 3,
          s.width / 2 + mw,
          my - er,
        );
      case MascotMood.caring:
        m.moveTo(s.width / 2 - mw * 0.8, my);
        m.quadraticBezierTo(
          s.width / 2,
          my + er * 1.6,
          s.width / 2 + mw * 0.8,
          my,
        );
      case MascotMood.worried:
        m.moveTo(s.width / 2 - mw * 0.8, my + er);
        m.quadraticBezierTo(
          s.width / 2,
          my - er * 1.4,
          s.width / 2 + mw * 0.8,
          my + er,
        );
    }
    c.drawPath(m, ink);
  }

  @override
  bool shouldRepaint(_MascotPainter o) => o.mood != mood || o.color != color;
}

/// Seven small drops: filled = every dose due that day was taken.
class StreakDrops extends StatelessWidget {
  /// Oldest to newest. true = adherent, false = not, null = nothing was due.
  final List<bool?> days;
  final Color fill, empty;
  final String semantics;
  const StreakDrops({
    super.key,
    required this.days,
    required this.fill,
    required this.empty,
    required this.semantics,
  });
  @override
  Widget build(BuildContext context) => Semantics(
    label: semantics,
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.ltr,
      children: [
        for (final d in days)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: SizedBox(
              width: 14,
              height: 17,
              child: CustomPaint(
                painter: _DropPainter(
                  d == true ? 1 : 0,
                  0,
                  fill,
                  d == null ? Colors.transparent : empty,
                  d == null ? empty : fill,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
