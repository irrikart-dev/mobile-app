import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../components/product/catalog_product_card.dart';
import '../../../components/ui/ui.dart';
import '../../../core/utils/formatters.dart';
import '../../../entry_point_tab.dart';
import '../../../models/cart_state.dart';
import '../../../models/catalog_data.dart';
import '../../../models/catalog_product.dart';
import '../../../models/variant_options.dart';
import '../../../models/wishlist_state.dart';
import '../../../route/route_constants.dart';
import '../../reviews/view/product_reviews_screen.dart';
import '../../reviews/view/reviews_providers.dart';
import 'components/add_to_cart_bar.dart';
import 'components/bulk_order_card.dart';
import 'components/delivery_info_card.dart';
import 'components/manual_card.dart';
import 'components/pdp_reviews_section.dart';
import 'components/pdp_top_bar.dart';
import 'components/product_gallery.dart';
import 'components/product_overview.dart';
import 'components/spec_table.dart';
import 'components/variant_selector.dart';

/// Product detail page: a full-bleed sage gallery (photos, then the video)
/// under floating round buttons, overlapped by a white rounded sheet (brand,
/// name, price + stock, options, then un-boxed sections for the description,
/// specs, delivery, reviews, bulk quote and related products), with a sticky
/// quantity + add-to-cart footer. Price, stock, specs and the footer always
/// describe the selected variant.
class ProductDetailsScreen extends ConsumerStatefulWidget {
  const ProductDetailsScreen({super.key, required this.slug, this.variantId});

  final String slug;

  /// Variant to open on (from a cart or order line). Defaults to the first
  /// one that can be bought.
  final String? variantId;

  @override
  ConsumerState<ProductDetailsScreen> createState() =>
      _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends ConsumerState<ProductDetailsScreen> {
  final _scroll = ScrollController();
  int _qty = 1;
  late String? _selectedVariantId = widget.variantId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(recentlyViewedProvider.notifier).record(widget.slug);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _selectVariant(String id) {
    if (id == _selectedVariantId) return;
    setState(() {
      _selectedVariantId = id;
      _qty = 1;
    });
  }

  /// Back to the tab shell's Cart tab if this page sits on top of it;
  /// otherwise (deep link with no shell underneath) push the cart screen.
  void _goToCart() {
    if (!mounted) return;
    final nav = Navigator.of(context);
    final tab = ref.read(entryTabIndexProvider.notifier);
    var inShell = false;
    nav.popUntil((route) {
      if (route.settings.name == entryPointScreenRoute) {
        inShell = true;
        return true;
      }
      return route.isFirst;
    });
    if (inShell) {
      tab.state = 2;
    } else {
      nav.pushNamed(cartScreenRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogDataProvider);

    return catalog.when(
      skipLoadingOnRefresh: true,
      loading: () => const _PdpSkeleton(),
      error: (err, _) => Scaffold(
        appBar: const AppTopBar(),
        body: ErrorState(
          error: err,
          onRetry: () => ref.invalidate(catalogDataProvider),
        ),
      ),
      data: (data) {
        final product = data.productBySlug(widget.slug);
        if (product == null) {
          return Scaffold(
            appBar: const AppTopBar(),
            body: EmptyState(
              icon: Icons.inventory_2_rounded,
              title: 'Product not found',
              message: 'It may have been removed or is no longer available.',
              actionLabel: 'Go back',
              onAction: () => Navigator.maybePop(context),
            ),
          );
        }
        final variant = product.variants.firstWhere(
          (v) => v.id == _selectedVariantId,
          orElse: () =>
              product.defaultVariant ??
              CatalogVariant(
                id: product.variantId,
                sku: product.sku,
                size: null,
                color: null,
                unit: product.unit,
                price: product.price,
                stockQty: product.stockQty,
                available: product.stockQty,
              ),
        );
        final related = data
            .productsInCategory(product.category)
            .where((p) => p.slug != product.slug)
            .take(10)
            .toList();

        // Never let the chosen quantity exceed what can actually be bought:
        // stock, and the per-product limit less what the cart already holds.
        final inCart = ref
                .watch(cartControllerProvider)
                .valueOrNull
                ?.quantityOfProduct(product.id) ??
            0;
        final room = kMaxQtyPerProduct - inCart;
        final buyableQty = variant.available < room ? variant.available : room;
        final maxQty = buyableQty < 1 ? 1 : buyableQty;
        final qty = _qty.clamp(1, maxQty);

        final categoryLabel = product.categoryName.isNotEmpty
            ? product.categoryName
            : data.categoryById(product.category)?.name ?? '';

        return _ProductDetailsBody(
          scroll: _scroll,
          product: product,
          categoryLabel: categoryLabel,
          variant: variant,
          related: related,
          qty: qty,
          maxQty: maxQty,
          onQtyChanged: (q) => setState(() => _qty = q),
          onVariantChanged: _selectVariant,
          onGoToCart: _goToCart,
        );
      },
    );
  }
}

/// Horizontal padding for everything on the PDP sheet.
const double _pad = AppSpacing.mdPlus;

/// How far the content sheet rides up over the gallery. Zero: the sheet is
/// square-cornered and sits flush under the photo (client feedback).
const double _overlap = 0;

double _galleryHeight(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  // Full-bleed photo stage under the status bar: roughly square so a product
  // shot fills it edge to edge; capped on tablets.
  return MediaQuery.paddingOf(context).top + (width * 0.96).clamp(300.0, 560.0);
}

class _ProductDetailsBody extends ConsumerWidget {
  const _ProductDetailsBody({
    required this.scroll,
    required this.product,
    required this.categoryLabel,
    required this.variant,
    required this.related,
    required this.qty,
    required this.maxQty,
    required this.onQtyChanged,
    required this.onVariantChanged,
    required this.onGoToCart,
  });

  final ScrollController scroll;
  final CatalogProduct product;
  final String categoryLabel;
  final CatalogVariant variant;
  final List<CatalogProduct> related;
  final int qty;
  final int maxQty;
  final ValueChanged<int> onQtyChanged;
  final ValueChanged<String> onVariantChanged;
  final VoidCallback onGoToCart;

  void _openReviews(BuildContext context) => Navigator.pushNamed(
        context,
        productReviewsScreenRoute,
        arguments: ProductReviewsArgs(
          productId: product.id,
          productName: product.name,
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final isWishlisted = ref.watch(
      wishlistControllerProvider.select((s) => s.contains(product.slug)),
    );
    final cartCount = ref.watch(cartTotalItemsProvider);
    final galleryImages = product.images.isNotEmpty
        ? product.images
        : [if (product.displayImage != null) product.displayImage!];
    final topInset = MediaQuery.paddingOf(context).top;
    final galleryHeight = _galleryHeight(context);
    final options = VariantOptions.of(product.variants);
    final buyable = product.inStock && variant.buyable;
    final brand = product.brandName ?? '';
    final specs = [
      for (var i = 0; i < options.axes.length; i++)
        CatalogSpec(
          label: options.axes[i].title,
          value: options.valueOf(variant, i),
        ),
      ...product.specs,
      if (brand.isNotEmpty) CatalogSpec(label: 'Brand', value: brand),
      if (variant.sku.isNotEmpty) CatalogSpec(label: 'SKU', value: variant.sku),
    ];

    final hasManual =
        product.manualUrl != null && product.manualUrl!.isNotEmpty;

    final sections = <Widget>[
      if (product.features.isNotEmpty || product.description.trim().isNotEmpty)
        _Section(
          title: 'About this product',
          child: ProductOverview(
            features: product.features,
            description: product.description,
          ),
        ),
      // The manual PDF lives inside Specifications, right under the table
      // (client feedback), so it shows even when a product has no spec rows.
      if (specs.isNotEmpty || hasManual)
        _Section(
          title: 'Specifications',
          gap: AppSpacing.xs,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (specs.isNotEmpty) SpecTable(specs: specs),
              if (hasManual) ...[
                if (specs.isNotEmpty) const SizedBox(height: AppSpacing.smd),
                ManualCard(url: product.manualUrl!),
              ],
            ],
          ),
        ),
      _Section(
        title: 'Delivery & returns',
        gap: AppSpacing.xs,
        child: DeliveryInfoCard(
          onReturnsTap: () =>
              Navigator.pushNamed(context, productReturnsScreenRoute),
        ),
      ),
      _Section(
        title: 'Ratings & reviews',
        onSeeAll: () => _openReviews(context),
        child: PdpReviewsSection(
          productId: product.id,
          fallbackRating: product.rating,
          fallbackCount: product.reviewCount,
          onSeeAll: () => _openReviews(context),
        ),
      ),
    ];

    final sheet = DecoratedBox(
      decoration: BoxDecoration(color: c.background),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              _pad,
              AppSpacing.lg,
              _pad,
              AppSpacing.xl - 4,
            ),
            child: _TitleBlock(
              product: product,
              categoryLabel: categoryLabel,
              variant: variant,
              buyable: buyable,
              options: options,
              onRatingTap: () => _openReviews(context),
              onVariantChanged: onVariantChanged,
            ),
          ),
          for (final section in sections) ...[
            const Divider(height: 1, indent: _pad, endIndent: _pad),
            section,
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(_pad, AppSpacing.sm, _pad, 0),
            child: BulkOrderCard(
              productId: product.id,
              productName: product.name,
            ),
          ),
          if (related.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xlPlus),
            const SectionHeader(
              title: 'You may also like',
              subtitle: 'More from this category',
              padding: EdgeInsets.symmetric(horizontal: _pad),
            ),
            const SizedBox(height: AppSpacing.md),
            _RelatedRail(products: related),
          ],
          // Clears the floating glass Add-to-cart bar.
          SizedBox(height: 110 + MediaQuery.paddingOf(context).bottom),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: c.background,
      // The page scrolls behind the floating glass Add-to-cart bar.
      extendBody: true,
      bottomNavigationBar: AddToCartBar(
        product: product,
        variant: variant,
        buyable: buyable,
        qty: qty,
        maxQty: maxQty,
        onQtyChanged: onQtyChanged,
        onGoToCart: onGoToCart,
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            color: c.primary,
            onRefresh: () {
              ref.invalidate(productReviewsProvider);
              return ref.refresh(catalogDataProvider.future);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              controller: scroll,
              slivers: [
                SliverToBoxAdapter(
                  child: Stack(
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: galleryHeight,
                        child: ProductGallery(
                          // Re-key per product so the page resets when
                          // navigating between related products.
                          key: ValueKey(product.slug),
                          images: galleryImages,
                          isRemote: product.images.isNotEmpty ||
                              product.hasRemoteImage,
                          videoUrl: product.videoUrl,
                          height: galleryHeight,
                          overlap: _overlap,
                          dimmed: variant.hasPrice && !buyable,
                        ),
                      ),
                      // Wishlist sits on the photo's bottom-right corner
                      // (client feedback); cart stays in the top bar.
                      Positioned(
                        top: galleryHeight - _overlap - 44 - AppSpacing.smd,
                        right: AppSpacing.md,
                        child: Material(
                          color: c.background,
                          shape: const CircleBorder(),
                          elevation: 2,
                          child: AppIconButton(
                            icon: isWishlisted
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: isWishlisted ? c.wishlist : null,
                            tooltip: isWishlisted
                                ? 'Remove from wishlist'
                                : 'Add to wishlist',
                            onPressed: () => toggleWishlistWithFeedback(
                              context,
                              ref,
                              product.slug,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(top: galleryHeight - _overlap),
                        child: sheet,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ListenableBuilder(
              listenable: scroll,
              builder: (context, _) {
                final offset = scroll.hasClients ? scroll.offset : 0.0;
                // Turn solid just as the sheet's edge reaches the bar.
                final start = galleryHeight - _overlap - topInset - 120;
                final progress = (offset - start) / 56;
                return PdpTopBar(
                  progress: progress,
                  title: product.name,
                  price: variant.hasPrice
                      ? '${formatInr(variant.price)} ${formatUnit(variant.unitLabel)}'
                      : null,
                  onBack: () => Navigator.maybePop(context),
                  cartCount: cartCount,
                  onCart: onGoToCart,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// An un-boxed PDP section: generous vertical rhythm, an h3 title (with an
/// optional "See all"), then the content. The caller separates sections
/// with hairline dividers.
class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.child,
    this.onSeeAll,
    this.gap = AppSpacing.md,
  });

  final String title;
  final Widget child;
  final VoidCallback? onSeeAll;

  /// Space between the title and the content.
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        _pad,
        AppSpacing.xl - 4,
        _pad,
        AppSpacing.xl - 4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: title,
            padding: EdgeInsets.zero,
            onAction: onSeeAll,
          ),
          SizedBox(height: gap),
          child,
        ],
      ),
    );
  }
}

/// "18" for 18.0, "2.5" for 2.5.
String _gst(num rate) =>
    rate == rate.roundToDouble() ? rate.toInt().toString() : rate.toString();

class _TitleBlock extends StatelessWidget {
  const _TitleBlock({
    required this.product,
    required this.categoryLabel,
    required this.variant,
    required this.buyable,
    required this.options,
    required this.onRatingTap,
    required this.onVariantChanged,
  });

  final CatalogProduct product;
  final String categoryLabel;
  final CatalogVariant variant;
  final bool buyable;
  final VariantOptions options;
  final VoidCallback onRatingTap;
  final ValueChanged<String> onVariantChanged;

  /// The tagline, unless it only repeats the start of the description —
  /// imported ones are the description cut short with an ellipsis.
  String get _tagline {
    final tagline = product.tagline.trim();
    final start = tagline.replaceFirst(RegExp(r'\s*(…|\.\.\.)$'), '');
    return product.description.trim().startsWith(start) ? '' : tagline;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (label, tone) = !buyable
        ? ('Out of stock', Tone.error)
        : variant.available <= 5
            ? ('Only ${variant.available} left', Tone.warning)
            : ('In stock', Tone.success);
    final overline = [product.brandName ?? '', categoryLabel]
        .where((s) => s.isNotEmpty)
        .join(' · ');
    final tagline = _tagline;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (overline.isNotEmpty) ...[
          Text(
            overline.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.overline.copyWith(color: c.primary),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
        ],
        Text(product.name, style: context.text.h1),
        // The price sits right under the name, big and in brand colour, so
        // it reads as part of the title (client feedback: never small or
        // hidden).
        const SizedBox(height: AppSpacing.sm),
        if (variant.hasPrice) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: formatInr(variant.price),
                        style: context.text.priceLarge.copyWith(
                          fontSize: 30,
                          color: c.primary,
                          height: 1.1,
                        ),
                      ),
                      TextSpan(
                        text: '  ${formatUnit(variant.unitLabel)}',
                        style: context.text.body.copyWith(
                          color: c.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: StatusPill(label: label, tone: tone, dot: true),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            product.gstRate != null && product.gstRate! > 0
                ? 'Inclusive of ${_gst(product.gstRate!)}% GST'
                : 'Inclusive of all taxes',
            style: context.text.caption.copyWith(
              color: c.textSecondary,
              fontSize: 13,
            ),
          ),
        ] else ...[
          Text(
            'Price on request',
            style: context.text.h2.copyWith(color: c.primary),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Ask for a quote and our team will get back to you.',
            style: context.text.captionMuted,
          ),
        ],
        if (tagline.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.smd),
          Text(
            tagline,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySecondary,
          ),
        ],
        // With no reviews yet, the reviews section below says so.
        if (product.reviewCount > 0)
          InkWell(
            onTap: onRatingTap,
            borderRadius: AppRadius.xsAll,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RatingLabel(
                    rating: product.rating,
                    count: product.reviewCount,
                    compact: false,
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: AppIconSize.sm,
                    color: c.textMuted,
                  ),
                ],
              ),
            ),
          ),
        if (options.axes.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          VariantSelector(
            options: options,
            selected: variant,
            onSelected: onVariantChanged,
          ),
        ],
      ],
    );
  }
}

/// "You may also like" — frameless product cards, aligned to the sheet's
/// padding rather than the app-wide gutter.
class _RelatedRail extends StatelessWidget {
  const _RelatedRail({required this.products});

  final List<CatalogProduct> products;

  static const double _cardWidth = 156;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _cardWidth + kProductCardContentHeight + 2,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: _pad),
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md - 2),
        itemBuilder: (context, i) => SizedBox(
          width: _cardWidth,
          child: CatalogProductCard(product: products[i]),
        ),
      ),
    );
  }
}

class _PdpSkeleton extends StatelessWidget {
  const _PdpSkeleton();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final topInset = MediaQuery.paddingOf(context).top;
    final galleryHeight = _galleryHeight(context);
    const tile = ShimmerBox(
      height: 44,
      width: 84,
      borderRadius: AppRadius.mdAll,
    );

    return Scaffold(
      backgroundColor: c.background,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: galleryHeight,
            child: ColoredBox(color: c.tint),
          ),
          Padding(
            padding: EdgeInsets.only(top: galleryHeight - _overlap),
            child: DecoratedBox(
              decoration: BoxDecoration(color: c.background),
              child: const SizedBox(
                width: double.infinity,
                child: Padding(
                  padding:
                      EdgeInsets.fromLTRB(_pad, AppSpacing.xl - 4, _pad, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(height: 10, width: 90),
                      SizedBox(height: AppSpacing.smd),
                      ShimmerBox(height: 26, width: 240),
                      SizedBox(height: AppSpacing.sm),
                      ShimmerBox(height: 14, width: 200),
                      SizedBox(height: AppSpacing.lg),
                      ShimmerBox(height: 30, width: 140),
                      SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          tile,
                          SizedBox(width: AppSpacing.sm),
                          tile,
                          SizedBox(width: AppSpacing.sm),
                          tile,
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: topInset + AppSpacing.xs,
            left: AppSpacing.md,
            child: Material(
              color: c.background,
              shape: const CircleBorder(),
              child: AppIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Back',
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
