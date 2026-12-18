import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irrikart/core/auth/profile_api.dart';
import 'package:irrikart/core/legal/terms.dart';
import 'package:irrikart/core/storage/local_store.dart';
import 'package:irrikart/route/route_constants.dart';
import 'package:irrikart/screens/auth/views/terms_acceptance_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeProfile extends Fake implements ProfileApi {
  int accepted = 0;

  @override
  Future<String?> acceptedTermsVersion() async => null;

  @override
  Future<void> acceptTerms(String version) async => accepted++;
}

void main() {
  test('new accounts go to the terms screen, accepted ones go home', () async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore(await SharedPreferences.getInstance());
    expect(routeAfterSignIn(store, 'u1'), termsAcceptanceScreenRoute);
    await store.setTermsVersionFor('u1', TermsConfig.version);
    expect(routeAfterSignIn(store, 'u1'), entryPointScreenRoute);
    // another person on the same phone is still asked
    expect(routeAfterSignIn(store, 'u2'), termsAcceptanceScreenRoute);
    // an older accepted version asks again
    await store.setTermsVersionFor('u2', '2000-01-01');
    expect(routeAfterSignIn(store, 'u2'), termsAcceptanceScreenRoute);
  });

  testWidgets('the checkbox only unlocks after scrolling to the end',
      (t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    final profile = _FakeProfile();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          profileApiProvider.overrideWithValue(profile),
        ],
        child: const MaterialApp(home: TermsAcceptanceScreen()),
      ),
    );
    // the text is a real asset read: let it land, then build the list
    for (var i = 0; i < 20 && find.byType(ListView).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
    }
    await t.pumpAndSettle();

    expect(find.text('Terms and Conditions'), findsWidgets);
    Checkbox box() => t.widget<Checkbox>(find.byType(Checkbox));
    expect(box().onChanged, isNull);
    expect(find.text('Scroll to the end to enable the checkbox'), findsOne);

    // halfway is not enough
    final list = find.byType(Scrollable).last;
    await t.drag(list, const Offset(0, -3000));
    await t.pumpAndSettle();
    expect(box().onChanged, isNull);

    await t.fling(list, const Offset(0, -200000), 20000);
    await t.pumpAndSettle();
    for (var i = 0; i < 40 && box().onChanged == null; i++) {
      await t.drag(list, const Offset(0, -20000));
      await t.pumpAndSettle();
    }
    expect(box().onChanged, isNotNull);

    final accept = find.widgetWithText(InkWell, 'Accept & continue');
    expect(t.widget<InkWell>(accept).onTap, isNull);
    await t.tap(find.byType(Checkbox));
    await t.pump();
    expect(box().value, isTrue);
  });
}
