import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Illustration for the "Buying in bulk?" banner: a pallet stacked with taped
/// cartons, a coil of drip pipe leaning on it and a discount tag — drawn, not
/// an image, so it stays crisp at any size and needs no asset.
class BulkCratesArt extends StatelessWidget {
  const BulkCratesArt({super.key, this.tag = const Color(0xFF8FD31D)});

  /// Tape and price-tag colour (brand leaf green by default).
  final Color tag;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _CratesPainter(tag), size: Size.infinite);
  }
}

class _CratesPainter extends CustomPainter {
  _CratesPainter(this.tag);

  final Color tag;

  // design space; scaled to fit and centred
  static const double _w = 140;
  static const double _h = 150;
  static const double _cos30 = 0.8660254;

  // iso grid origin (front corner of the pallet, on the floor)
  static const Offset _origin = Offset(68, 140);

  Offset _iso(double u, double v, double z) =>
      Offset(_origin.dx + (u - v) * _cos30, _origin.dy - (u + v) * 0.5 - z);

  void _box(
    Canvas canvas, {
    required double u,
    required double v,
    required double z,
    required double s,
    required double h,
    required Color top,
    required Color left,
    required Color right,
    Color? tape,
  }) {
    final p = _iso(u, v, z), l = _iso(u, v + s, z), r = _iso(u + s, v, z);
    final pt = _iso(u, v, z + h),
        lt = _iso(u, v + s, z + h),
        rt = _iso(u + s, v, z + h),
        bt = _iso(u + s, v + s, z + h);
    Path quad(Offset a, Offset b, Offset c, Offset d) => Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(c.dx, c.dy)
      ..lineTo(d.dx, d.dy)
      ..close();
    final fill = Paint()..isAntiAlias = true;
    canvas.drawPath(quad(l, p, pt, lt), fill..color = left);
    canvas.drawPath(quad(p, r, rt, pt), fill..color = right);
    canvas.drawPath(quad(pt, rt, bt, lt), fill..color = top);

    if (tape != null) {
      // a strip of tape over the lid, running down the front-right face
      const t = 0.16; // tape half-width as a share of the box
      final a = _iso(u + s * (0.5 - t), v, z + h);
      final b = _iso(u + s * (0.5 + t), v, z + h);
      final c = _iso(u + s * (0.5 + t), v + s, z + h);
      final d = _iso(u + s * (0.5 - t), v + s, z + h);
      canvas.drawPath(
        quad(a, b, c, d),
        fill..color = tape.withValues(alpha: 0.95),
      );
      final e = _iso(u + s * (0.5 - t), v, z + h * 0.62);
      final f = _iso(u + s * (0.5 + t), v, z + h * 0.62);
      canvas.drawPath(
        quad(a, b, f, e),
        fill..color = Color.lerp(tape, Colors.black, 0.18)!,
      );
    }
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = Colors.black.withValues(alpha: 0.12);
    canvas.drawPath(quad(pt, rt, bt, lt), edge);
    canvas.drawLine(p, pt, edge);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / _w, size.height / _h);
    canvas.save();
    canvas.translate(
      (size.width - _w * scale) / 2,
      (size.height - _h * scale) / 2,
    );
    canvas.scale(scale);

    // soft halo behind the stack
    canvas.drawCircle(
      const Offset(74, 84),
      62,
      Paint()..color = Colors.white.withValues(alpha: 0.09),
    );
    canvas.drawCircle(
      const Offset(74, 84),
      44,
      Paint()..color = Colors.white.withValues(alpha: 0.07),
    );

    // floor shadow
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(70, 141), width: 112, height: 14),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    const kraftTop = Color(0xFFEBC68F);
    const kraftLeft = Color(0xFFCF9F63);
    const kraftRight = Color(0xFFB8874D);

    // pallet
    _box(
      canvas,
      u: 0,
      v: 0,
      z: 0,
      s: 56,
      h: 8,
      top: const Color(0xFFAD7E4D),
      left: const Color(0xFF8C6239),
      right: const Color(0xFF74512F),
    );
    // back carton, then front carton, then one on top
    _box(
      canvas,
      u: 29,
      v: 12,
      z: 8,
      s: 26,
      h: 26,
      top: kraftTop,
      left: kraftLeft,
      right: kraftRight,
      tape: tag,
    );
    _box(
      canvas,
      u: 2,
      v: 12,
      z: 8,
      s: 26,
      h: 26,
      top: kraftTop,
      left: kraftLeft,
      right: kraftRight,
      tape: tag,
    );
    _box(
      canvas,
      u: 9,
      v: 16,
      z: 34,
      s: 22,
      h: 22,
      top: kraftTop,
      left: kraftLeft,
      right: kraftRight,
      tape: tag,
    );

    // coil of drip pipe leaning on the pallet
    const coil = Offset(117, 116);
    for (var i = 0; i < 4; i++) {
      final rx = 15.0 - i * 3.2, ry = 21.0 - i * 4.4;
      final rect = Rect.fromCenter(center: coil, width: rx * 2, height: ry * 2);
      canvas.drawOval(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..color = const Color(0xFF262A27),
      );
      canvas.drawArc(
        rect,
        math.pi * 1.1,
        math.pi * 0.55,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.35),
      );
    }

    // discount tag, hanging at an angle
    canvas.save();
    canvas.translate(30, 40);
    canvas.rotate(-0.26);
    final tagRect = RRect.fromRectAndCorners(
      const Rect.fromLTWH(-4, -15, 40, 30),
      topLeft: const Radius.circular(4),
      bottomLeft: const Radius.circular(4),
      topRight: const Radius.circular(9),
      bottomRight: const Radius.circular(9),
    );
    canvas.drawRRect(
      tagRect.shift(const Offset(1.5, 2.5)),
      Paint()..color = Colors.black.withValues(alpha: 0.18),
    );
    canvas.drawRRect(tagRect, Paint()..color = tag);
    canvas.drawCircle(
      const Offset(28, 0),
      2.6,
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );
    final label = TextPainter(
      text: const TextSpan(
        text: '%',
        style: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w900,
          color: Color(0xFF1E2A10),
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(11 - label.width / 2, -label.height / 2));
    canvas.restore();

    // a few sparkles
    final spark = Paint()..color = Colors.white.withValues(alpha: 0.7);
    for (final o in const [Offset(112, 30), Offset(124, 58), Offset(58, 22)]) {
      canvas.drawCircle(o, 1.6, spark);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_CratesPainter old) => old.tag != tag;
}
