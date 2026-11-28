import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// "Liquid glass" surface, in the spirit of iOS 26: the backdrop is blurred
/// *and* saturated (so colours behind it glow through), tinted, lit by a
/// soft top sheen, and outlined by a specular rim that is bright where the
/// light hits (top-left) and fades away from it.
///
/// Built from stock Flutter (BackdropFilter + painters), so it runs on every
/// platform and Flutter version — no experimental GPU renderer required.
/// One backdrop copy per instance: use it for a few floating elements
/// (nav bar, floating buttons), never for list items.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    required this.borderRadius,
    required this.tint,
    this.blur = 22,
    this.saturation = 1.8,
    this.rimOpacity = 0.55,
    this.sheenOpacity = 0.18,
    this.shadows,
    this.padding,
    this.backdrop = true,
  });

  final Widget child;
  final BorderRadius borderRadius;

  /// Fill laid over the blurred backdrop — keep it translucent (alpha 0.3–0.8).
  final Color tint;
  final double blur;

  /// 1 = unchanged; >1 makes colours behind the glass more vivid.
  final double saturation;
  final double rimOpacity;
  final double sheenOpacity;
  final List<BoxShadow>? shadows;
  final EdgeInsetsGeometry? padding;

  /// False skips the backdrop blur (no extra GPU pass) — for glass drawn on
  /// top of another [GlassSurface], e.g. the nav bar's selection lens.
  final bool backdrop;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: borderRadius, boxShadow: shadows),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: _maybeBackdrop(
          child: CustomPaint(
            foregroundPainter: _GlassRimPainter(
              borderRadius: borderRadius,
              rimOpacity: rimOpacity,
            ),
            // Tint first, then the sheen on top (a decoration's gradient
            // would otherwise replace its colour).
            child: ColoredBox(
              color: tint,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: sheenOpacity),
                      Colors.white.withValues(alpha: 0),
                    ],
                    stops: const [0, 0.55],
                  ),
                ),
                child: padding == null
                    ? child
                    : Padding(padding: padding!, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _maybeBackdrop({required Widget child}) => backdrop
      ? BackdropFilter(
          filter: ui.ImageFilter.compose(
            outer: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            inner: _saturate(saturation),
          ),
          child: child,
        )
      : child;

  static ColorFilter _saturate(double s) {
    const r = 0.2126, g = 0.7152, b = 0.0722;
    final i = 1 - s;
    return ColorFilter.matrix(<double>[
      r * i + s, g * i, b * i, 0, 0, //
      r * i, g * i + s, b * i, 0, 0, //
      r * i, g * i, b * i + s, 0, 0, //
      0, 0, 0, 1, 0,
    ]);
  }
}

/// Specular edge: a hairline whose brightness follows a diagonal light —
/// strong top-left, a faint secondary bounce bottom-right.
class _GlassRimPainter extends CustomPainter {
  _GlassRimPainter({required this.borderRadius, required this.rimOpacity});

  final BorderRadius borderRadius;
  final double rimOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect).deflate(0.6);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: rimOpacity),
          Colors.white.withValues(alpha: rimOpacity * 0.08),
          Colors.white.withValues(alpha: rimOpacity * 0.45),
        ],
        stops: const [0, 0.55, 1],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_GlassRimPainter old) =>
      old.rimOpacity != rimOpacity || old.borderRadius != borderRadius;
}
