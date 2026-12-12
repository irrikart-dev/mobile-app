import 'catalog_product.dart';

/// One choice the shopper makes on the product page — "Size", "Connection",
/// "Colour" — and its values in catalogue order.
class OptionAxis {
  const OptionAxis(this.title, this.values);

  final String title;
  final List<String> values;
}

/// Turns a product's flat variant list into the separate choices shoppers
/// expect, and maps a set of choices back to the one variant (SKU) to buy.
///
/// The backend stores a variant as `size` + `color` + unit. Catalogue sizes
/// often hold two facts — `1½" (50 mm) – Threaded`, `2 LPH @ 15 cm` — so a
/// size is split in two, but only when the variants form a *complete* grid
/// of both halves. Anything less regular stays one plain list, so a label
/// can never be split into choices that don't exist.
class VariantOptions {
  VariantOptions._(this.axes, this._variants, this._values);

  factory VariantOptions.of(List<CatalogVariant> variants) {
    if (variants.length < 2) return VariantOptions._(const [], variants, {});

    final columns = <(String, List<String?>)>[
      ..._sizeColumns([for (final v in variants) v.size]),
      ('Colour', [for (final v in variants) v.color]),
      ('Pack', [for (final v in variants) v.packLabel]),
    ].where((c) => c.$2.toSet().length > 1).toList();

    // Every variant must fill every choice, and no two may share the same
    // answers; otherwise fall back to a single list of whole labels.
    final rows = {
      for (var i = 0; i < variants.length; i++)
        columns.map((c) => c.$2[i]).join('\u0000'),
    };
    final regular = columns.every((c) => !c.$2.contains(null)) &&
        rows.length == variants.length;
    if (!regular) {
      final labels = [for (final v in variants) v.label];
      final unique = labels.toSet().length == labels.length;
      columns
        ..clear()
        ..add((
          'Option',
          unique ? labels : [for (final v in variants) '${v.label} (${v.sku})'],
        ));
    }

    return VariantOptions._(
      [for (final c in columns) OptionAxis(c.$1, _distinct(c.$2))],
      variants,
      {
        for (var i = 0; i < variants.length; i++)
          variants[i].id: [for (final c in columns) c.$2[i]!],
      },
    );
  }

  /// Empty when there is nothing to choose.
  final List<OptionAxis> axes;
  final List<CatalogVariant> _variants;

  /// Variant id → its value on each axis.
  final Map<String, List<String>> _values;

  String valueOf(CatalogVariant variant, int axis) =>
      _values[variant.id]![axis];

  /// Whether [value] can be combined with [current]'s other choices as is.
  bool combines(CatalogVariant current, int axis, String value) =>
      _matches(pick(current, axis, value), current) >= axes.length - 1;

  /// The variant to show after choosing [value] on [axis]: the one keeping
  /// the most of [current]'s other choices, in-stock ones winning ties.
  CatalogVariant pick(CatalogVariant current, int axis, String value) {
    if (valueOf(current, axis) == value) return current;
    int score(CatalogVariant v) =>
        _matches(v, current) * 2 + (v.buyable ? 1 : 0);
    return _variants
        .where((v) => valueOf(v, axis) == value)
        .reduce((a, b) => score(b) > score(a) ? b : a);
  }

  int _matches(CatalogVariant a, CatalogVariant b) => [
        for (var i = 0; i < axes.length; i++)
          if (valueOf(a, i) == valueOf(b, i)) i,
      ].length;

  static List<String> _distinct(List<String?> values) =>
      values.whereType<String>().toSet().toList();

  static List<(String, List<String?>)> _sizeColumns(List<String?> sizes) {
    for (final separator in const [' – ', ' @ ']) {
      final parts = [for (final s in sizes) s?.split(separator)];
      if (parts.any((p) => p == null || p.length != 2)) continue;
      final first = [for (final p in parts) p![0].trim()];
      final second = [for (final p in parts) p![1].trim()];
      final a = first.toSet().length;
      final b = second.toSet().length;
      if (a < 2 || b < 2 || a * b != sizes.toSet().length) continue;
      return [
        (_title(first), first),
        (separator == ' @ ' ? 'Spacing' : _title(second), second),
      ];
    }
    return [(_title(_distinct(sizes)), sizes)];
  }

  // ponytail: titles are read off the values because the backend has no
  // option names; add a name field to the variant if admins need their own.
  static final _titles = <(RegExp, String)>[
    (RegExp(r'\bLPH\b'), 'Flow rate'),
    (RegExp(r'\bplants?\b', caseSensitive: false), 'Covers'),
    (RegExp(r'\bnozzle\b', caseSensitive: false), 'Nozzle'),
    (RegExp(r'\bmounted\b', caseSensitive: false), 'Mounting'),
    (
      RegExp(
        r'\b(thread(ed)?|solvent|barbed|male|female|connection)\b',
        caseSensitive: false,
      ),
      'Connection',
    ),
    (RegExp('°'), 'Spray pattern'),
    (RegExp(r'''\d\s*(mm|cm|m|inch)\b|["″”]|^DN\d'''), 'Size'),
  ];

  static String _title(List<String> values) {
    for (final (pattern, title) in _titles) {
      if (values.every(pattern.hasMatch)) return title;
    }
    return 'Option';
  }
}
