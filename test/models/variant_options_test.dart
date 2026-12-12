import 'package:flutter_test/flutter_test.dart';
import 'package:irrikart/models/catalog_product.dart';
import 'package:irrikart/models/variant_options.dart';
import 'package:irrikart/screens/product/views/components/gallery_video.dart';

CatalogVariant v(
  String id, {
  String? size,
  String? color,
  int stock = 5,
  num price = 100,
  String unit = 'piece',
  bool pack = false,
}) =>
    CatalogVariant.fromJson({
      'id': id,
      'sku': 'SKU-$id',
      'size': size,
      'color': color,
      'unit': unit,
      'price': price,
      'stockQty': stock,
      if (pack) ...{
        'packOf': {'id': 'x', 'unit': 'piece'},
        'unitsPerPack': 12,
      },
    });

List<CatalogVariant> sizes(List<String> s) =>
    [for (final (i, size) in s.indexed) v('$i', size: size)];

Map<String, List<String>> axes(VariantOptions o) =>
    {for (final a in o.axes) a.title: a.values};

void main() {
  test('a size holding two facts becomes two choices', () {
    expect(
      axes(
        VariantOptions.of(
          sizes([
            '1½" (50 mm) – Threaded',
            '1½" (50 mm) – Solvent',
            '2" (63 mm) – Threaded',
            '2" (63 mm) – Solvent',
          ]),
        ),
      ),
      {
        'Size': ['1½" (50 mm)', '2" (63 mm)'],
        'Connection': ['Threaded', 'Solvent'],
      },
    );
    expect(
      axes(
        VariantOptions.of(
          sizes([
            for (final f in ['2', '4', '8'])
              for (final s in ['15', '30', '40']) '$f LPH @ $s cm',
          ]),
        ),
      ),
      {
        'Flow rate': ['2 LPH', '4 LPH', '8 LPH'],
        'Spacing': ['15 cm', '30 cm', '40 cm'],
      },
    );
  });

  test('an incomplete grid is never split', () {
    // Model and size always go together: one choice, not two.
    final swing = VariantOptions.of(
      sizes(['MI 10SJ – ½" × ½" Male', 'MI 20SJ – ¾" × ¾" Male']),
    );
    expect(swing.axes.single.values, hasLength(2));
    final hole = VariantOptions.of(
      sizes(['1" – Threaded', '1" – Solvent', '2" – Threaded']),
    );
    expect(hole.axes.single.values, hasLength(3));
  });

  test('size and colour are separate; picking keeps the other choice', () {
    final red1 = v('r1', size: '16 mm', color: 'Red');
    final red2 = v('r2', size: '20 mm', color: 'Red', stock: 0);
    final blue1 = v('b1', size: '16 mm', color: 'Blue');
    final o = VariantOptions.of([red1, red2, blue1]);
    expect(axes(o), {
      'Size': ['16 mm', '20 mm'],
      'Colour': ['Red', 'Blue'],
    });
    expect(o.pick(red1, 1, 'Blue').id, 'b1');
    expect(o.pick(red1, 0, '20 mm').id, 'r2');
    expect(o.combines(red1, 1, 'Red'), isTrue);
    expect(o.combines(red1, 1, 'Blue'), isTrue);
    // There is no blue 20 mm: the tile says so, and lands on a real variant.
    expect(o.combines(red2, 1, 'Blue'), isFalse);
    expect(o.pick(red2, 1, 'Blue').id, 'b1');
  });

  test('every variant can be reached, whatever the data looks like', () {
    for (final variants in [
      sizes(['a', 'b', 'c']),
      [v('1', size: 'a'), v('2', color: 'Red'), v('3')],
      [v('1', size: 'a'), v('2', size: 'a')],
      [v('1'), v('2', unit: 'dozen', pack: true)],
      [
        for (final s in ['1"', '2"']) ...[
          v('$s-p', size: s),
          v('$s-d', size: s, unit: 'dozen', pack: true),
        ],
      ],
    ]) {
      final o = VariantOptions.of(variants);
      for (final target in variants) {
        var at = variants.first;
        for (var i = 0; i < o.axes.length; i++) {
          at = o.pick(at, i, o.valueOf(target, i));
        }
        expect(at.id, target.id);
      }
    }
    expect(VariantOptions.of([v('1', size: 'a')]).axes, isEmpty);
  });

  test('a product opens on, and is sold by, a variant that can be bought', () {
    CatalogProduct product(List<Map<String, dynamic>> variants) =>
        CatalogProduct.fromJson({
          'slug': 's',
          'name': 'n',
          'category': 'c',
          'price': 900,
          'stockQty': 0,
          'variants': variants,
        });
    final p = product([
      {'id': 'out', 'price': 900, 'stockQty': 0},
      {'id': 'in', 'price': 700, 'stockQty': 3},
    ]);
    expect(
      [p.buyable, p.defaultVariant!.id, p.fromPrice, p.hasPriceRange],
      [true, 'in', 700, true],
    );
    // Not priced yet is never "free".
    final unpriced = product([
      {'id': 'a', 'price': 0, 'stockQty': 9},
    ]);
    expect(unpriced.buyable, isFalse);
  });

  test('video ids from the links admins paste', () {
    for (final url in [
      'https://www.youtube.com/watch?v=aqz-KE-bpKQ',
      'https://m.youtube.com/watch?app=desktop&v=aqz-KE-bpKQ&t=3s',
      'https://youtu.be/aqz-KE-bpKQ?si=abc',
      'https://youtube.com/shorts/aqz-KE-bpKQ',
      'https://www.youtube.com/embed/aqz-KE-bpKQ',
      ' http://www.youtube.com/live/aqz-KE-bpKQ ',
    ]) {
      expect(youtubeId(url), 'aqz-KE-bpKQ', reason: url);
    }
    expect(youtubeId('https://vimeo.com/123'), isNull);
    expect(youtubeId('https://www.youtube.com/@irriworld'), isNull);
  });
}
