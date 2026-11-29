import 'package:flutter_test/flutter_test.dart';
import 'package:irrikart/models/catalog_category.dart';
import 'package:irrikart/models/catalog_data.dart';
import 'package:irrikart/models/catalog_product.dart';

CatalogCategory _cat(String id, {String? parentId}) => CatalogCategory.fromJson(
      {'id': id, 'name': id, if (parentId != null) 'parentId': parentId},
    );

CatalogProduct _product(String slug, String category) =>
    CatalogProduct.fromJson({
      'id': 'p_$slug',
      'slug': slug,
      'name': slug,
      'category': category,
      'price': 100,
    });

void main() {
  final data = CatalogData.forTesting(
    categories: [
      _cat('drip'),
      _cat('emitters', parentId: 'drip'),
      _cat('laterals', parentId: 'drip'),
      _cat('pumps'),
      _cat('orphan', parentId: 'deleted'),
    ],
    products: [
      _product('kit', 'drip'),
      _product('dripper', 'emitters'),
      _product('pipe', 'laterals'),
      _product('motor', 'pumps'),
    ],
  );

  test('browse screens show top-level categories, keeping orphans', () {
    expect(data.topCategories.map((c) => c.id), ['drip', 'pumps', 'orphan']);
  });

  test('a parent lists its own and its sub-categories\' products', () {
    expect(data.subcategoriesOf('drip').map((c) => c.id),
        ['emitters', 'laterals'],);
    expect(data.productsInCategory('drip').map((p) => p.slug),
        ['kit', 'dripper', 'pipe'],);
    expect(data.productsInCategory('emitters').map((p) => p.slug), ['dripper']);
    expect(data.subcategoriesOf('pumps'), isEmpty);
  });
}
