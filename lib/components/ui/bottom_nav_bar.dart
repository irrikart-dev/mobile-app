import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../../core/theme/tokens/color_tokens.dart';
import '../../core/theme/tokens/radius_tokens.dart';
import '../../core/theme/tokens/spacing_tokens.dart';
import '../../core/utils/context_ext.dart';
import 'badges.dart';
import 'glass_surface.dart';
import 'native_glass.dart';

class NavItem {
  const NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.sfSymbol = 'circle',
    this.badge = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;

  /// SF Symbol for the iOS 26+ system tab bar; its `.fill` variant is used
  /// when selected.
  final String sfSymbol;
  final int badge;
}

/// Floating liquid-glass navigation (liquid_glass_renderer): a refracting,
/// green-tinted glass capsule
/// (content scrolls visibly underneath it, `Scaffold.extendBody`) with a
/// bright glass lens that glides to the selected tab with a slight jelly
/// stretch. Inactive tabs are icons; the selected tab shows its label.
class AppBottomNavBar extends StatefulWidget {
  const AppBottomNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  State<AppBottomNavBar> createState() => _AppBottomNavBarState();
}

class _AppBottomNavBarState extends State<AppBottomNavBar>
    with SingleTickerProviderStateMixin {
  static const _barPadding = 6.0;
  static const _lensHeight = 48.0;

  late final AnimationController _ctl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
    value: 1,
  );
  late int _from = widget.currentIndex;

  @override
  void didUpdateWidget(covariant AppBottomNavBar old) {
    super.didUpdateWidget(old);
    if (old.currentIndex != widget.currentIndex) {
      _from = old.currentIndex;
      _ctl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  /// Active slot is wider; long labels ("Categories") a bit more again.
  int _flex(int i, int active) =>
      i == active ? (widget.items[i].label.length > 6 ? 3 : 2) : 1;

  List<double> _widths(double total, int active) {
    final flexes = [
      for (var i = 0; i < widget.items.length; i++) _flex(i, active),
    ];
    final sum = flexes.fold<int>(0, (a, b) => a + b);
    return [for (final f in flexes) total * f / sum];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (kNativeGlass) {
      return NativeTabBar(
        tint: c.primary,
        currentIndex: widget.currentIndex,
        onTap: widget.onTap,
        tabs: [
          for (final item in widget.items)
            NativeTab(
              label: item.label,
              icon: item.sfSymbol,
              activeIcon: '${item.sfSymbol}.fill',
              badge: item.badge,
            ),
        ],
      );
    }
    final dark = context.isDark;
    final inset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.gutter,
        0,
        AppSpacing.gutter,
        inset + AppSpacing.navFloatGap,
      ),
      // Real liquid glass (liquid_glass_renderer): refraction, bevel glint
      // and frost from iOS 27 regular glass, tinted brand green. Falls back
      // to FakeGlass automatically where Impeller / Flutter GPU isn't
      // available.
      child: LiquidGlassLayer(
        settings: LiquidGlassSettings.ios27Regular(
          brightness: dark ? Brightness.dark : Brightness.light,
          tintAmount: 0.5,
        ),
        defaultAppearance: LiquidGlassAppearance.ios27Regular(
          brightness: dark ? Brightness.dark : Brightness.light,
          tint: c.navBar.withValues(alpha: dark ? 0.55 : 0.7),
        ),
        child: LiquidGlass(
          shape: const LiquidRoundedSuperellipse(
            borderRadius: AppSpacing.navBarHeight / 2,
          ),
          shadows: c.shadowFloating,
          child: SizedBox(
            height: AppSpacing.navBarHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: _barPadding),
              child: LayoutBuilder(
                builder: (context, constraints) => AnimatedBuilder(
                  animation: _ctl,
                  builder: (context, _) =>
                      _buildTrack(context, constraints.maxWidth, dark),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrack(BuildContext context, double width, bool dark) {
    final c = context.colors;
    final to = widget.currentIndex;
    final layoutT = Curves.easeOutCubic.transform(_ctl.value);
    final lensT = Curves.easeOutBack.transform(_ctl.value);

    final fromW = _widths(width, _from);
    final toW = _widths(width, to);
    final widths = [
      for (var i = 0; i < fromW.length; i++)
        lerpDouble(fromW[i], toW[i], layoutT)!,
    ];

    double left(List<double> w, int index) =>
        w.take(index).fold<double>(0, (a, b) => a + b);

    // The lens glides from the old slot to the new one, overshooting a
    // touch, and stretches mid-flight like a drop of liquid.
    final lensLeft = lerpDouble(left(fromW, _from), left(toW, to), lensT)!;
    final lensWidth = lerpDouble(fromW[_from], toW[to], lensT)!;
    final stretch = math.sin(math.pi * _ctl.value) * 14;

    final activeFg = dark ? AppColors.white : c.navBar;
    final idleFg = c.onNavBar.withValues(alpha: 0.78);

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.centerLeft,
      children: [
        Positioned(
          left: lensLeft + 2 - stretch / 2,
          width: math.max(0, lensWidth - 4 + stretch),
          top: (AppSpacing.navBarHeight - _lensHeight) / 2,
          height: _lensHeight,
          child: GlassSurface(
            backdrop: false,
            borderRadius: AppRadius.pillAll,
            tint: dark
                ? c.accent.withValues(alpha: 0.88)
                : Colors.white.withValues(alpha: 0.9),
            sheenOpacity: dark ? 0.22 : 0.5,
            rimOpacity: 0.85,
            shadows: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
            child: const SizedBox.expand(),
          ),
        ),
        Row(
          children: [
            for (var i = 0; i < widget.items.length; i++)
              SizedBox(
                width: widths[i],
                height: AppSpacing.navBarHeight,
                child: _NavButton(
                  item: widget.items[i],
                  active: i == to,
                  fg: i == to ? activeFg : idleFg,
                  onTap: () {
                    if (i != widget.currentIndex) {
                      HapticFeedback.selectionClick();
                    }
                    widget.onTap(i);
                  },
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.active,
    required this.fg,
    required this.onTap,
  });

  final NavItem item;
  final bool active;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(active ? item.activeIcon : item.icon, size: 22, color: fg),
        if (item.badge > 0)
          Positioned(top: -6, right: -9, child: CountBadge(count: item.badge)),
      ],
    );

    return Semantics(
      selected: active,
      button: true,
      label: item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // While a slot is still growing into its active width the label
        // waits, so the content never outgrows the slot mid-animation.
        child: LayoutBuilder(
          builder: (context, constraints) {
            final showLabel = active && constraints.maxWidth >= 84;
            return Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: showLabel ? 14 : 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    icon,
                    if (showLabel) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            item.label,
                            maxLines: 1,
                            softWrap: false,
                            style: context.text.label.copyWith(
                              color: fg,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
