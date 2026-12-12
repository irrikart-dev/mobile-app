import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irrikart/core/auth/auth_service.dart';
import 'package:irrikart/core/firebase/firebase_bootstrap.dart';
import 'package:irrikart/core/storage/local_store.dart';
import 'package:irrikart/core/theme/app_theme.dart';
import 'package:irrikart/models/cart_state.dart';
import 'package:irrikart/models/catalog_data.dart';
import 'package:irrikart/models/review_data.dart';
import 'package:irrikart/screens/product/views/product_details_screen.dart';
import 'package:irrikart/screens/reviews/view/reviews_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/_fixtures.dart';

void main() {
  // The default test font is far wider than the app's, so overflow checks
  // need the real one.
  setUpAll(() async {
    const dir = 'assets/fonts/plus_jakarta_sans/PlusJakartaSans';
    final loader = FontLoader('Plus Jakarta Sans');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      final bytes = File('$dir-$w.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  });

  // Smallest supported phone with enlarged text: an overflow fails the test.
  testWidgets('the chosen variant is the one added to the cart', (t) async {
    t.view.physicalSize = const Size(320, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final valve = product(
      'valve',
      variants: [
        for (final (i, (size, stock)) in const [
          ('2" (63 mm) – Threaded', 0),
          ('2" (63 mm) – Solvent', 9),
          ('3" (90 mm) – Threaded', 9),
          ('3" (90 mm) – Solvent', 9),
        ].indexed)
          {'id': 'v$i', 'size': size, 'price': 100 + i, 'stockQty': stock},
      ],
    );

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseStatusProvider
              .overrideWithValue(FirebaseStatus.notConfigured),
          sharedPreferencesProvider.overrideWithValue(prefs),
          catalogDataProvider.overrideWith((ref) async => catalog([valve])),
          productReviewsProvider
              .overrideWith((ref, id) async => <ProductReview>[]),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: 1.4,
            child: child!,
          ),
          home: const ProductDetailsScreen(slug: 'valve'),
        ),
      ),
    );
    await t.pumpAndSettle();

    // Opens on the first variant in stock, not the sold-out default.
    expect(find.text('Add to cart · ₹101'), findsOneWidget);

    await t.tap(find.text('3" (90 mm)').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Add to cart · ₹103'));
    await t.pump(const Duration(seconds: 1));

    final cart = ProviderScope.containerOf(
      t.element(find.byType(ProductDetailsScreen)),
    ).read(cartControllerProvider).requireValue;
    expect(cart.items.single.variantId, 'v3');
    expect(cart.items.single.variantLabel, '3" (90 mm) – Solvent');
    await t.pumpAndSettle(const Duration(seconds: 1));
  });
}
