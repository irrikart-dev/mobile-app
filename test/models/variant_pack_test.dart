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
    expect([piece.isPack, piece.label], [false, 'piece']);
    expect([dozen.isPack, dozen.label, dozen.available], [true, 'Dozen · 12 pieces', 4]);
  });
}
