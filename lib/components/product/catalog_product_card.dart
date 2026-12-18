import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens/radius_tokens.dart';
import '../../core/theme/tokens/spacing_tokens.dart';
import '../../core/utils/context_ext.dart';
import '../../models/cart_state.dart';
import '../../models/catalog_product.dart';
import '../../models/wishlist_state.dart';
import '../../route/route_constants.dart';
import '../catalog_image.dart';
import '../ui/badges.dart';
import '../ui/dialogs.dart';
import '../ui/pressable.dart';
import '../ui/price.dart';
import '../ui/quantity_stepper.dart';
import '../ui/rating.dart';
import 'add_to_cart.dart';

/// Height of everything below the square image tile. Fixed — every line has
/// a fixed height and text scaling is clamped inside the card — so grids can
/// use an exact `mainAxisExtent` and never overflow.
const double kProductCardContentHeight = 96;

/// Frameless product card for grids and rails: a rounded sage image tile
/// (wishlist heart, stock badge, and a round "+" that becomes a quantity
/// stepper once the item is in the cart), then name, price and rating set
/// directly on the canvas — no card border.
class CatalogProductCard extends ConsumerWidget {
  const CatalogProductCard({super.key, required this.product, this.onTap});

  final CatalogProduct product;

  /// Defaults to opening the product page.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final isWishlisted = ref.watch(
      wishlistControllerProvider.select((s) => s.contains(product.slug)),
    );

    final open = onTap ??
        () => Navigator.pushNamed(
              context,
              productDetailsScreenRoute,
              arguments: product.slug,
            );

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1,
      child: PressableScale(
        onTap: open,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: AppRadius.lgAll,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: c.tint,
                      child: Opacity(
                        opacity:
                            product.buyable || product.fromPrice <= 0 ? 1 : 0.5,
                        // Light mode: product shots (white studio backdrop)
                        // are multiplied onto the sage so they sit *in* the
                        // tile instead of as a white square on top of it.
                        child: context.isDark
                            ? CatalogImage(
                                source: product.displayImage,
                                isRemote: product.hasRemoteImage,
                              )
                            : Padding(
                                padding: const EdgeInsets.all(14),
                                child: CatalogImage(
                                  source: product.displayImage,
                                  isRemote: product.hasRemoteImage,
                                  fit: BoxFit.contain,
                                  color: c.tint,
                                  colorBlendMode: BlendMode.multiply,
                                ),
                              ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: WishlistHeart(
                        active: isWishlisted,
                        onTap: () => toggleWishlistWithFeedback(
                          context,
                          ref,
                          product.slug,
                        ),
                      ),
                    ),
                    if (!product.buyable && product.fromPrice > 0)
                      const Positioned(
                        left: 10,
                        top: 10,
                        child: AppBadge(label: 'SOLD OUT'),
                      ),
                    Positioned(
                      right: 10,
                      bottom: 10,
                      left: 10,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: _CartAction(product: product, onChoose: open),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              height: kProductCardContentHeight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(2, 10, 2, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Natural height (1–2 lines): price follows the name
                    // directly; the fixed outer box absorbs the difference.
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleSm.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 22,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (product.fromPrice <= 0)
                            Text(
                              'Price on request',
                              style: context.text.label,
                            )
                          else ...[
                            if (product.hasPriceRange)
                              Padding(
                                padding:
                                    const EdgeInsets.only(right: 4, bottom: 2),
                                child: Text(
                                  'From',
                                  style: context.text.captionMuted,
                                ),
                              ),
                            Flexible(child: PriceText(product.fromPrice)),
                            if (!product.hasPriceRange)
                              Padding(
                                padding:
                                    const EdgeInsets.only(left: 4, bottom: 2),
                                child: Text(
                                  '/ ${product.unit}',
                                  style: context.text.captionMuted,
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 16,
                      child: product.reviewCount == 0 && product.hasOptions
                          ? Text(
                              '${product.variants.length} options',
                              style: context.text.captionMuted,
                            )
                          : RatingLabel(
                              rating: product.rating,
                              count: product.reviewCount,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Toggles [slug] on the wishlist and, if the server refused (signed in),
/// tells the user once the heart has rolled back.
Future<void> toggleWishlistWithFeedback(
  BuildContext context,
  WidgetRef ref,
  String slug,
) async {
  final ok = await ref.read(wishlistControllerProvider.notifier).toggle(slug);
  if (!ok && context.mounted) {
    AppSnack.error(context, WishlistController.errorMessage);
  }
}

/// Round heart button over product media.
class WishlistHeart extends StatelessWidget {
  const WishlistHeart({
    super.key,
    required this.active,
    required this.onTap,
    this.size = 32,
  });

  final bool active;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: active ? 'Remove from wishlist' : 'Add to wishlist',
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: c.surface.withValues(alpha: 0.94),
            shape: BoxShape.circle,
            boxShadow: c.shadowCard,
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, a) => ScaleTransition(
              scale: Tween(begin: 0.6, end: 1.0).animate(
                CurvedAnimation(parent: a, curve: Curves.elasticOut),
              ),
              child: child,
            ),
            child: Icon(
              active ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              key: ValueKey(active),
              size: size * 0.53,
              color: active ? c.wishlist : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// "Add" button / quantity stepper, depending on whether this product's
/// variant is already a cart line. A product with options opens its page
/// instead ([onChoose]) — which variant to add isn't ours to guess.
class _CartAction extends ConsumerStatefulWidget {
  const _CartAction({required this.product, required this.onChoose});

  final CatalogProduct product;
  final VoidCallback onChoose;

  @override
  ConsumerState<_CartAction> createState() => _CartActionState();
}

class _CartActionState extends ConsumerState<_CartAction> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      // Signed out this lands in the device's guest cart — no sign-in
      // needed until checkout.
      await action();
    } catch (e) {
      if (mounted) AppSnack.error(context, cartErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final product = widget.product;
    final line = ref.watch(
      cartControllerProvider.select(
        (s) => s.valueOrNull?.items
            .where(
                (l) => !product.hasOptions && l.variantId == product.variantId)
            .firstOrNull,
      ),
    );
    final notifier = ref.read(cartControllerProvider.notifier);

    if (!product.buyable && line == null) return const SizedBox.shrink();

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutBack,
      transitionBuilder: (child, a) => ScaleTransition(
        scale: a,
        alignment: Alignment.centerRight,
        child: FadeTransition(opacity: a, child: child),
      ),
      child: line == null
          ? Material(
              key: const ValueKey('add'),
              color: c.primary,
              shape: const CircleBorder(),
              elevation: 2,
              shadowColor: c.primary.withValues(alpha: 0.4),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _busy
                    ? null
                    : () {
                        HapticFeedback.lightImpact();
                        if (product.hasOptions) return widget.onChoose();
                        _run(() => addToCart(context, ref, product.variantId));
                      },
                child: SizedBox.square(
                  dimension: 36,
                  child: Center(
                    child: _busy
                        ? SizedBox.square(
                            dimension: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: c.textOnPrimary,
                            ),
                          )
                        : Icon(
                            Icons.add_rounded,
                            size: 22,
                            color: c.textOnPrimary,
                            semanticLabel: product.hasOptions
                                ? 'Choose options'
                                : 'Add to cart',
                          ),
                  ),
                ),
              ),
            )
          : SizedBox(
              key: const ValueKey('stepper'),
              width: double.infinity,
              child: QuantityStepper(
                value: line.quantity,
                // no-options products have one variant, so the line is the
                // whole product
                max: line.available < kMaxQtyPerProduct
                    ? line.available
                    : kMaxQtyPerProduct,
                onMaxReached: line.quantity >= kMaxQtyPerProduct
                    ? () => AppSnack.show(context, perProductLimitMessage)
                    : null,
                allowRemove: true,
                filled: true,
                busy: _busy,
                size: StepperSize.sm,
                onChanged: (next) => _run(
                  () => next <= 0
                      ? notifier.remove(line.id)
                      : notifier.setQuantity(line.id, next),
                ),
              ),
            ),
    );
  }
}

/// Two-column (three on tablets) product grid as a sliver, with the exact
/// row height cards need.
class SliverProductGrid extends StatelessWidget {
  const SliverProductGrid({
    super.key,
    required this.products,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
    this.onProductTap,
  });

  final List<CatalogProduct> products;
  final EdgeInsets padding;

  /// Overrides the default "open product page" tap.
  final void Function(CatalogProduct product)? onProductTap;

  static const double spacing = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: padding,
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.crossAxisExtent;
          final columns = width >= 600 ? 3 : 2;
          final tile = (width - spacing * (columns - 1)) / columns;
          return SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: spacing,
              crossAxisSpacing: spacing,
              mainAxisExtent: tile + kProductCardContentHeight + 2,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, i) => CatalogProductCard(
                product: products[i],
                onTap: onProductTap == null
                    ? null
                    : () => onProductTap!(products[i]),
              ),
              childCount: products.length,
            ),
          );
        },
      ),
    );
  }
}

/// Horizontal product rail (home sections, "You may also like").
class ProductRail extends StatelessWidget {
  const ProductRail({super.key, required this.products, this.cardWidth = 164});

  final List<CatalogProduct> products;
  final double cardWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: cardWidth + kProductCardContentHeight + 2,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.smd),
        itemBuilder: (context, i) => SizedBox(
          width: cardWidth,
          child: CatalogProductCard(product: products[i]),
        ),
      ),
    );
  }
}
