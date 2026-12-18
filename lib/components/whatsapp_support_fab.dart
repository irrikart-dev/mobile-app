import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';

import '../core/theme/tokens/spacing_tokens.dart';
import '../core/utils/whatsapp_launcher.dart';
import '../entry_point_tab.dart';
import '../models/cart_state.dart';
import '../route/route_constants.dart';
import '../route/route_tracker.dart';
import 'ui/app_glass.dart';

/// WhatsApp's own brand green — the one hard-coded colour outside the theme,
/// because the button must read as "WhatsApp", not as an IrriKart action.
const _whatsAppGreen = Color(0xFF25D366);

/// Screens without the button: the pre-home flow (onboarding, sign-in, terms —
/// client feedback: it starts at the homepage) and order processing, where
/// payment is in flight and the screen must not be left.
const _hiddenOn = {
  onbordingScreenRoute,
  logInScreenRoute,
  signUpScreenRoute,
  termsAcceptanceScreenRoute,
  orderProcessingScreenRoute,
};

/// Screens with a sticky bottom bar (add to cart, pay, save…): the button
/// rides just above it.
const _aboveFooterOn = {
  productDetailsScreenRoute,
  checkoutScreenRoute,
  thanksForOrderScreenRoute,
  addressesScreenRoute,
  addNewAddressesScreenRoute,
  userInfoScreenRoute,
};

/// Height of a sticky footer (`StickyFooter.clearance`, less its own top gap).
const double _footerLift = 108;

/// Index of the Cart tab inside the shell — it has its own checkout bar.
const _cartTabIndex = 2;

/// Floating WhatsApp support button, mounted once above the navigator (see
/// `IrriKartApp`'s `MaterialApp.builder`), so it is on every screen. It moves
/// out of the way of bottom bars and hides while the keyboard, a sheet or a
/// dialog is up.
class WhatsAppSupportFab extends ConsumerWidget {
  const WhatsAppSupportFab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(entryTabIndexProvider);
    // The cart's checkout bar only shows when the cart has items.
    final cartHasItems = ref.watch(cartTotalItemsProvider) > 0;

    return ListenableBuilder(
      listenable: Listenable.merge([currentRouteName, openPopupCount]),
      builder: (context, _) {
        final route = currentRouteName.value;
        final inShell = route == entryPointScreenRoute;
        final media = MediaQuery.of(context);
        final keyboardUp = media.viewInsets.bottom > 0;
        final hidden = route == null ||
            _hiddenOn.contains(route) ||
            openPopupCount.value > 0 ||
            keyboardUp;
        final inset = media.padding.bottom;
        final bottom = inset +
            (inShell ? AppSpacing.navBarHeight + AppSpacing.navFloatGap : 0) +
            (_aboveFooterOn.contains(route) ||
                    (cartHasItems &&
                        (route == cartScreenRoute ||
                            (inShell && tab == _cartTabIndex)))
                ? _footerLift
                : 0) +
            AppSpacing.md;

        return AnimatedPositioned(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          right: AppSpacing.md,
          bottom: bottom,
          child: AnimatedScale(
            scale: hidden ? 0 : 1,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutBack,
            child: IgnorePointer(
              ignoring: hidden,
              child: Semantics(
                button: true,
                label: 'Chat with IrriKart support on WhatsApp',
                // WhatsApp-green liquid glass bubble.
                child: AppGlass(
                  tint: _whatsAppGreen.withValues(alpha: 0.85),
                  nativeTint: _whatsAppGreen,
                  shadows: const [
                    BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 14,
                      offset: Offset(0, 6),
                    ),
                  ],
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => openWhatsAppSupport(context),
                      child: const SizedBox.square(
                        dimension: 54,
                        child: Center(
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedWhatsapp,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
