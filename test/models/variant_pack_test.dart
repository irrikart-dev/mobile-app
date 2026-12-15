import 'package:flutter_test/flutter_test.dart';
import 'package:irrikart/models/catalog_product.dart';

void main() {
  test('a pack variant says what is in it; a plain one keeps its name', () {
    final piece = CatalogVariant.fromJson(
      {'id': 'v1', 'unit': 'piece', 'price': 10, 'stockQty': 50, 'available': 50},
    );
    final dozen = CatalogVariant.fromJson({
      'id': 'v2',
      'unit': 'dozen',
      'price': 110,
      'stockQty': 4,
      'available': 4,
      'packOf': {'id': 'v1', 'unit': 'piece'},
      'unitsPerPack': 12,
    });
    expect([piece.isPack, piece.label], [false, 'Piece']);
    expect([dozen.isPack, dozen.label, dozen.available], [true, 'Dozen · 12 pieces', 4]);
  });

  test('a pack with its own stock says how many it holds', () {
    final pack = CatalogVariant.fromJson({
      'id': 'v3',
      'size': '16mm',
      'unit': 'pack',
      'price': 120,
      'stockQty': 9,
      'unitsPerPack': 4,
    });
    final meter = CatalogVariant.fromJson({'id': 'v4', 'unit': 'meter', 'price': 8});
    expect([pack.isPack, pack.unitLabel, pack.label], [true, 'pack of 4', '16mm · Pack of 4']);
    expect([meter.isPack, meter.unitLabel, meter.label], [false, 'meter', 'Meter']);
  });
}
