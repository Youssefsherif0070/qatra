import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// The Qatra mark: a water drop with a small pulse line inside.
/// "Qatra" (قطرة) means "drop" in Arabic.
class QatraMark extends StatelessWidget {
  final double size;

  /// true: white drop on the brand gradient tile (app icon style).
  /// false: teal drop only.
  final bool tile;
  const QatraMark({super.key, this.size = 96, this.tile = true});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: QatraPainter(tile: tile),
  );
}

class QatraPainter extends CustomPainter {
  final bool tile;

  /// Draw only the white drop (for adaptive-icon foreground / notification icon).
  final bool foregroundOnly;
  const QatraPainter({this.tile = true, this.foregroundOnly = false});

  static Path drop(double w, double h, double ox, double oy) {
    Offset p(double x, double y) => Offset(ox + x * w, oy + y * h);
    final path = Path()..moveTo(p(0.5, 0.06).dx, p(0.5, 0.06).dy);
    path.cubicTo(
      p(0.62, 0.26).dx,
      p(0.62, 0.26).dy,
      p(0.84, 0.44).dx,
      p(0.84, 0.44).dy,
      p(0.84, 0.62).dx,
      p(0.84, 0.62).dy,
    );
    path.cubicTo(
      p(0.84, 0.82).dx,
      p(0.84, 0.82).dy,
      p(0.68, 0.94).dx,
      p(0.68, 0.94).dy,
      p(0.5, 0.94).dx,
      p(0.5, 0.94).dy,
    );
    path.cubicTo(
      p(0.32, 0.94).dx,
      p(0.32, 0.94).dy,
      p(0.16, 0.82).dx,
      p(0.16, 0.82).dy,
      p(0.16, 0.62).dx,
      p(0.16, 0.62).dy,
    );
    path.cubicTo(
      p(0.16, 0.44).dx,
      p(0.16, 0.44).dy,
      p(0.38, 0.26).dx,
      p(0.38, 0.26).dy,
      p(0.5, 0.06).dx,
      p(0.5, 0.06).dy,
    );
    return path.shift(Offset.zero);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rect = Offset.zero & size;
    if (tile && !foregroundOnly) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(s * 0.26)),
        Paint()..shader = Brand.gradient.createShader(rect),
      );
    }
    // Drop sits inside the tile with some padding.
    final inner = tile ? s * 0.62 : s;
    final off = (s - inner) / 2;
    final dropPath = drop(inner, inner, off, off + (tile ? s * 0.01 : 0));
    canvas.drawPath(
      dropPath,
      Paint()..color = tile ? Colors.white : Brand.teal,
    );
    // Pulse line inside the drop.
    Offset q(double x, double y) => Offset(off + x * inner, off + y * inner);
    final pulse = Path()
      ..moveTo(q(0.30, 0.64).dx, q(0.30, 0.64).dy)
      ..lineTo(q(0.42, 0.64).dx, q(0.42, 0.64).dy)
      ..lineTo(q(0.48, 0.52).dx, q(0.48, 0.52).dy)
      ..lineTo(q(0.56, 0.78).dx, q(0.56, 0.78).dy)
      ..lineTo(q(0.62, 0.64).dx, q(0.62, 0.64).dy)
      ..lineTo(q(0.70, 0.64).dx, q(0.70, 0.64).dy);
    canvas.drawPath(
      pulse,
      Paint()
        ..color = tile ? Brand.teal : Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = inner * 0.055
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant QatraPainter old) =>
      old.tile != tile || old.foregroundOnly != foregroundOnly;
}
