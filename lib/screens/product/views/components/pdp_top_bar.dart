import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../../../../components/ui/ui.dart';

/// Floating PDP top bar. Over the gallery it's just round buttons on soft
/// discs; once the gallery scrolls away ([progress] → 1) it fades into a
/// solid bar with the product name, and the discs settle into sage.
class PdpTopBar extends StatelessWidget {
  const PdpTopBar({
    super.key,
    required this.progress,
    required this.title,
    this.price,
    required this.onBack,
    required this.cartCount,
    required this.onCart,
  });

  final double progress;
  final String title;

  /// "₹1,200 / pack of 4" shown under the title once the bar turns solid.
  final String? price;
  final VoidCallback onBack;
  final int cartCount;
  final VoidCallback onCart;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final top = MediaQuery.paddingOf(context).top;
    final t = progress.clamp(0.0, 1.0);
    // Over the sage gallery the discs are page-coloured; on the solid bar
    // they become sage so they still read as buttons.
    final disc = Color.lerp(c.background, c.tint, t)!;

    Widget button({
      required IconData icon,
      required String tooltip,
      required VoidCallback onPressed,
      Color? color,
      int badge = 0,
    }) {
      final content = Material(
        type: MaterialType.transparency,
        child: AppIconButton(
          icon: icon,
          tooltip: tooltip,
          color: color,
          badgeCount: badge,
          iconSize: AppIconSize.md - 1,
          onPressed: onPressed,
        ),
      );
      // iOS 26+: Apple's own Liquid Glass circles, clear over the photo.
      if (kNativeGlass) return NativeGlass(child: content);
      // Elsewhere liquid_glass_renderer; the tint firms up into plain discs
      // as the bar turns solid.
      return LiquidGlass(
        shape: const LiquidOval(),
        appearance: LiquidGlassAppearance.ios27Regular(
          brightness: context.isDark ? Brightness.dark : Brightness.light,
          tint: disc.withValues(alpha: 0.35 + 0.65 * t),
        ),
        child: content,
      );
    }

    final row = Row(
      children: [
        button(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Back',
          onPressed: onBack,
        ),
        const SizedBox(width: AppSpacing.smd),
        Expanded(
          child: Opacity(
            opacity: ((t - 0.5) * 2).clamp(0.0, 1.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.h3,
                ),
                if (price != null)
                  Text(
                    price!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.label.copyWith(
                      color: c.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.smd),
        button(
          icon: Icons.shopping_bag_outlined,
          tooltip: 'Cart',
          badge: cartCount,
          onPressed: onCart,
        ),
      ],
    );

    // Status-bar strip is always solid brand colour (client feedback): the
    // photo starts below it instead of running under the clock / Wi-Fi.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(color: c.primary, child: SizedBox(height: top)),
          _bar(context, row, t),
        ],
      ),
    );
  }

  Widget _bar(BuildContext context, Widget row, double t) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: c.background.withValues(alpha: t),
        border: Border(
          bottom: BorderSide(color: c.divider.withValues(alpha: t)),
        ),
      ),
      // One layer for all three discs: the backdrop is sampled once.
      child: kNativeGlass
          ? row
          : LiquidGlassLayer(
              settings: LiquidGlassSettings.ios27Regular(
                brightness: context.isDark ? Brightness.dark : Brightness.light,
              ),
              child: row,
            ),
    );
  }
}
