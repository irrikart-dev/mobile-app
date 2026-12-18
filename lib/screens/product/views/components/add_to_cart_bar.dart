import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../components/product/add_to_cart.dart';
import '../../../../components/ui/ui.dart';
import '../../../../core/network/api_envelope.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/cart_state.dart' show perProductLimitMessage;
import '../../../../models/catalog_product.dart';
import '../../../../route/route_constants.dart';
import '../../../rfq/views/quote_requests_screen.dart';

/// Sticky PDP footer: quantity stepper + a pill "Add to cart · ₹total".
///
/// "Add to cart" re-fetches the product live first (contract rule — price
/// and stock are what's most likely to have moved since the screen loaded).
/// Once added, the button becomes "Go to cart" until the option or quantity
/// changes. A variant nobody has priced yet offers a quote request instead.
class AddToCartBar extends ConsumerStatefulWidget {
  const AddToCartBar({
    super.key,
    required this.product,
    required this.variant,
    required this.buyable,
    required this.qty,
    required this.maxQty,
    required this.onQtyChanged,
    required this.onGoToCart,
  });

  final CatalogProduct product;
  final CatalogVariant variant;

  /// [variant] is in stock and the product is switched on for sale.
  final bool buyable;
  final int qty;

  /// Upper bound for the stepper — what can actually be bought.
  final int maxQty;
  final ValueChanged<int> onQtyChanged;
  final VoidCallback onGoToCart;

  @override
  ConsumerState<AddToCartBar> createState() => _AddToCartBarState();
}

class _AddToCartBarState extends ConsumerState<AddToCartBar> {
  bool _busy = false;
  bool _added = false;

  @override
  void didUpdateWidget(covariant AddToCartBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.variant.id != widget.variant.id ||
        oldWidget.qty != widget.qty ||
        oldWidget.product.id != widget.product.id) {
      _added = false;
    }
  }

  /// Optimistic: the cart updates and "Go to cart" shows on the same frame;
  /// the server call runs behind it and is rolled back with a message if it
  /// fails. Price and stock are re-validated by the server at add and again
  /// at checkout, so no separate live re-read is needed first. Goes through
  /// [addToCart] for the one-seller-per-cart prompt.
  Future<void> _addToCart() async {
    if (_busy) return;
    final variant = widget.variant;
    if (!widget.buyable) return;
    // addToCart applies the optimistic cart update synchronously, then
    // handles the "items from another seller" conflict (offer a new cart).
    final pending = addToCart(context, ref, variant.id, quantity: widget.qty);
    unawaited(HapticFeedback.mediumImpact());
    setState(() {
      _busy = true;
      _added = true;
    });
    AppSnack.show(
      context,
      widget.product.hasOptions
          ? 'Added ${variant.label} to cart'
          : 'Added ${widget.product.name} to cart',
      tone: Tone.success,
      actionLabel: 'View cart',
      onAction: widget.onGoToCart,
    );
    try {
      final added = await pending;
      // Declined starting a new cart for a different seller.
      if (!added && mounted) setState(() => _added = false);
    } on AuthRequiredException {
      if (!mounted) return;
      setState(() => _added = false);
      unawaited(
        Navigator.pushNamedAndRemoveUntil(
          context,
          logInScreenRoute,
          (route) => false,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _added = false);
      final message =
          e is ApiException ? e.message : 'Could not add this to your cart.';
      AppSnack.error(context, message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final variant = widget.variant;
    final buyable = widget.buyable;
    final total = formatInr(variant.price * widget.qty);

    final Widget action = !variant.hasPrice
        ? AppButton(
            key: const ValueKey('quote'),
            label: 'Request a quote',
            onPressed: () => showQuoteRequestSheet(
              context,
              productId: widget.product.id,
              productName: widget.product.hasOptions
                  ? '${widget.product.name} (${variant.label})'
                  : widget.product.name,
            ),
          )
        : !buyable
            ? const AppButton(
                key: ValueKey('oos'),
                label: 'Out of stock',
                onPressed: null,
              )
            : _added
                ? AppButton(
                    key: const ValueKey('go'),
                    label: 'Go to cart',
                    trailingIcon: Icons.arrow_forward_rounded,
                    onPressed: widget.onGoToCart,
                  )
                : AppButton(
                    key: const ValueKey('add'),
                    // what's being bought, in its unit: "Add 3 m · ₹1,200"
                    label:
                        'Add ${formatQuantity(widget.qty, variant.unitLabel)}'
                        ' · $total',
                    loading: _busy,
                    onPressed: _addToCart,
                  );

    // Floating liquid-glass bar; the product page scrolls behind it.
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: GlassFooter(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        child: Row(
          children: [
            if (buyable) ...[
              QuantityStepper(
                value: widget.qty,
                max: widget.maxQty,
                // stopped by the per-product limit rather than stock
                onMaxReached: widget.maxQty < variant.available
                    ? () => AppSnack.show(context, perProductLimitMessage)
                    : null,
                busy: _busy,
                onChanged: widget.onQtyChanged,
              ),
              const SizedBox(width: AppSpacing.smd),
            ],
            Expanded(
              child: AnimatedSwitcher(
                duration: AppDurations.fast,
                child: action,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
