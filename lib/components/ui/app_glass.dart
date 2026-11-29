import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../../core/utils/context_ext.dart';
import 'native_glass.dart';

/// The app's liquid-glass surface (liquid_glass_renderer, iOS 27 regular
/// glass): refraction, bevel glint and frost over whatever scrolls behind.
///
/// * [radius] null → a circle/oval; otherwise a rounded superellipse.
/// * [tint] defaults to the page surface at [tintAlpha] — enough body that
///   text on the glass stays readable over busy content.
///
/// Uses [LiquidGlass.auto]: inside a [LiquidGlassLayer] it shares that
/// layer's backdrop sample (cheap); on its own it creates one. Wrap a group
/// of siblings (a chip row, a set of buttons) in one [AppGlassLayer].
/// Falls back to FakeGlass automatically without Impeller / Flutter GPU.
class AppGlass extends StatelessWidget {
  const AppGlass({
    super.key,
    required this.child,
    this.radius,
    this.tint,
    this.tintAlpha = 0.6,
    this.shadows,
    this.nativeTint,
  });

  final Widget child;
  final double? radius;
  final Color? tint;
  final double tintAlpha;
  final List<BoxShadow>? shadows;

  /// iOS 26+ only: colour of the native glass itself (brand-green chip,
  /// WhatsApp bubble). Null → clear, untinted Liquid Glass; [tint] and
  /// [tintAlpha] are ignored there.
  final Color? nativeTint;

  @override
  Widget build(BuildContext context) {
    if (kNativeGlass) {
      return NativeGlass(radius: radius, tint: nativeTint, child: child);
    }
    final c = context.colors;
    final brightness = context.isDark ? Brightness.dark : Brightness.light;
    final r = radius;
    return LiquidGlass.auto(
      shape: r == null
          ? const LiquidOval()
          : LiquidRoundedSuperellipse(borderRadius: r),
      settings: LiquidGlassSettings.ios27Regular(brightness: brightness),
      appearance: LiquidGlassAppearance.ios27Regular(
        brightness: brightness,
        tint: tint ?? c.surface.withValues(alpha: tintAlpha),
      ),
      shadows: shadows ?? c.shadowRaised,
      child: child,
    );
  }
}

/// One shared backdrop sample for several [AppGlass] siblings.
class AppGlassLayer extends StatelessWidget {
  const AppGlassLayer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (kNativeGlass) return child;
    final brightness = context.isDark ? Brightness.dark : Brightness.light;
    return LiquidGlassLayer(
      settings: LiquidGlassSettings.ios27Regular(brightness: brightness),
      child: child,
    );
  }
}

/// Floating glass footer for sticky actions (Add to cart, Checkout, Pay):
/// inset from the edges, rounded, with the page scrolling visibly behind.
/// [bottom] is extra space below it (system inset, floating nav, …).
class GlassFooter extends StatelessWidget {
  const GlassFooter({
    super.key,
    required this.child,
    this.bottom = 0,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 12),
  });

  final Widget child;
  final double bottom;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, bottom + 10),
      child: AppGlass(
        radius: 30,
        tintAlpha: 0.72,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
