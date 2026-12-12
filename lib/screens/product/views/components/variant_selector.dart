import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../components/ui/ui.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/catalog_product.dart';
import '../../../../models/variant_options.dart';

/// The product's choices — one labelled row of tiles per option (Size,
/// Connection, Colour…). Choosing a value moves to the variant that keeps
/// the other choices. Nothing is shown for a product with one variant.
///
/// Sold-out values stay selectable, struck through: the shopper can still
/// look at that variant, and the page says it's out of stock.
class VariantSelector extends StatelessWidget {
  const VariantSelector({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final VariantOptions options;
  final CatalogVariant selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < options.axes.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          _axis(context, i),
        ],
      ],
    );
  }

  Widget _axis(BuildContext context, int i) {
    final axis = options.axes[i];
    final current = options.valueOf(selected, i);
    final targets = {
      for (final value in axis.values) value: options.pick(selected, i, value),
    };
    // A price under each tile only helps when this choice changes it.
    final showPrice = targets.values.map((v) => v.price).toSet().length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: '${axis.title}: ',
            style: context.text.bodySecondary,
            children: [TextSpan(text: current, style: context.text.bodyStrong)],
          ),
        ),
        const SizedBox(height: AppSpacing.smd - 2),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final MapEntry(key: value, value: target) in targets.entries)
              _OptionTile(
                label: value,
                detail: !showPrice
                    ? null
                    : !target.hasPrice
                        ? 'On request'
                        : target.buyable
                            ? formatInr(target.price)
                            : 'Sold out',
                swatch: axis.title == 'Colour' ? _swatch(value) : null,
                selected: value == current,
                available: options.combines(selected, i, value) &&
                    (target.buyable || !target.hasPrice),
                onTap: () => onSelected(target.id),
              ),
          ],
        ),
      ],
    );
  }

  /// Real-world colours, not theme colours — null for names not listed, which
  /// then show as text only.
  static Color? _swatch(String name) => switch (name.trim().toLowerCase()) {
        'black' => const Color(0xFF1C1C1C),
        'white' => const Color(0xFFFFFFFF),
        'grey' || 'gray' => const Color(0xFF8A8F94),
        'red' => const Color(0xFFD32F2F),
        'orange' => const Color(0xFFF57C00),
        'yellow' => const Color(0xFFFBC02D),
        'green' => const Color(0xFF388E3C),
        'blue' => const Color(0xFF1976D2),
        'purple' => const Color(0xFF7B1FA2),
        'brown' => const Color(0xFF6D4C41),
        _ => null,
      };
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.detail,
    required this.swatch,
    required this.selected,
    required this.available,
    required this.onTap,
  });

  final String label;
  final String? detail;
  final Color? swatch;
  final bool selected;
  final bool available;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: [label, if (detail != null) detail!, if (!available) 'unavailable']
          .join(', '),
      excludeSemantics: true,
      child: Material(
        color: selected ? c.primarySoft : Colors.transparent,
        borderRadius: AppRadius.mdAll,
        child: InkWell(
          borderRadius: AppRadius.mdAll,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 56),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.smd + 2,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.mdAll,
              // Same width either way, so selecting never shifts the row.
              border: Border.all(
                color: selected ? c.primary : c.borderStrong,
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (swatch != null) ...[
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: swatch,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.borderStrong),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: context.text.label.copyWith(
                          color: available
                              ? (selected ? c.onPrimarySoft : c.textPrimary)
                              : c.textMuted,
                          decoration:
                              available ? null : TextDecoration.lineThrough,
                        ),
                      ),
                      if (detail != null)
                        Text(detail!, style: context.text.captionMuted),
                    ],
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
