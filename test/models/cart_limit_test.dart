import 'package:flutter_test/flutter_test.dart';
import 'package:irrikart/models/cart_state.dart';

CartLine _line(String id, String productId, int qty, {int available = 50}) =>
    CartLine(
      id: id,
      variantId: 'v-$id',
      productId: productId,
      name: 'Item $id',
      slug: 'item-$id',
      image: null,
      sku: 'SKU-$id',
      unit: 'piece',
      quantity: qty,
      price: 100,
      lineTotal: 100 * qty,
      available: available,
    );

Cart _cart(List<CartLine> items) => Cart(
      id: 'c1',
      status: 'ACTIVE',
      items: items,
      itemCount: items.fold(0, (s, l) => s + l.quantity),
      subtotal: 0,
      total: 0,
    );

void main() {
  test('limit is shared across a product’s variants', () {
    final a = _line('a', 'p1', 2);
    final b = _line('b', 'p1', 1);
    final other = _line('c', 'p2', 4);
    final cart = _cart([a, b, other]);

    expect(cart.quantityOfProduct('p1'), 3);
    expect(cart.maxForLine(a), kMaxQtyPerProduct - 1); // 4: b holds 1
    expect(cart.maxForLine(b), kMaxQtyPerProduct - 2); // 3: a holds 2
    expect(cart.maxForLine(other), kMaxQtyPerProduct);
  });

  test('stock still wins when it is lower than the limit', () {
    final low = _line('a', 'p1', 1, available: 2);
    expect(_cart([low]).maxForLine(low), 2);
  });
}
