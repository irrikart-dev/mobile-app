import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/tokens/duration_tokens.dart';
import '../../core/theme/tokens/radius_tokens.dart';
import '../../core/theme/tokens/spacing_tokens.dart';
import '../../core/utils/context_ext.dart';
import 'app_glass.dart';

/// Pill chip for filters, sort and choices (variant sizes, popular
/// searches). [dropdown] adds a caret for chips that open a sheet.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
    this.dropdown = false,
    this.enabled = true,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool dropdown;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = !enabled
        ? c.textDisabled
        : selected
            ? c.textOnPrimary
            : c.textPrimary;
    final glass = _GlassChips.of(context);
    final chip = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled && onTap != null
            ? () {
                HapticFeedback.selectionClick();
                onTap!();
              }
            : null,
        borderRadius: AppRadius.pillAll,
        child: AnimatedContainer(
          duration: AppDurations.fast,
          curve: AppCurves.standard,
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: glass ? Colors.transparent : (selected ? c.primary : c.tint),
            borderRadius: AppRadius.pillAll,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: context.text.label.copyWith(
                  color: fg,
                  decoration: enabled ? null : TextDecoration.lineThrough,
                ),
              ),
              if (dropdown) ...[
                const SizedBox(width: 2),
                Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: fg),
              ],
            ],
          ),
        ),
      ),
    );
    if (!glass) return chip;
    // Liquid-glass chip: selected ones are tinted brand green.
    return AppGlass(
      radius: 19,
      tint: selected
          ? c.primary.withValues(alpha: 0.88)
          : c.surface.withValues(alpha: 0.5),
      nativeTint: selected ? c.primary : null,
      shadows: const [],
      child: chip,
    );
  }
}

/// Marks a subtree whose [AppChip]s render as liquid glass.
class _GlassChips extends InheritedWidget {
  const _GlassChips({required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_GlassChips>() != null;

  @override
  bool updateShouldNotify(_GlassChips oldWidget) => false;
}

/// Horizontally scrolling chip row with page-gutter padding.
///
/// [glass] renders the chips as liquid glass sharing one backdrop sample —
/// for chip rows that float over scrolling content.
class ChipRow extends StatelessWidget {
  const ChipRow({super.key, required this.children, this.glass = false});

  final List<Widget> children;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final row = SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
        itemCount: children.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (_, i) => children[i],
      ),
    );
    if (!glass) return row;
    return AppGlassLayer(child: _GlassChips(child: row));
  }
}
