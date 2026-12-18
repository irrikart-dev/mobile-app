import 'package:flutter/material.dart';

import '../../../../components/ui/ui.dart';
import '../../../../core/utils/whatsapp_launcher.dart';
import '../../../rfq/views/quote_requests_screen.dart';
import 'bulk_crates_art.dart';

/// One-line "offline" notice: a small warning pill, not a banner block.
class HomeOfflineNotice extends StatelessWidget {
  const HomeOfflineNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Tooltip(
          message: 'Prices and stock may be out of date. Pull down to '
              'refresh once you’re back online.',
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.smd,
              AppSpacing.xs + 2,
              AppSpacing.md,
              AppSpacing.xs + 2,
            ),
            decoration: BoxDecoration(
              color: c.warningSoft,
              borderRadius: AppRadius.pillAll,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: AppIconSize.xs,
                  color: c.warning,
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    'Offline · showing saved prices',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.caption.copyWith(
                      color: c.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Three store promises set inline on the canvas — icon + two-line label,
/// no container.
class HomeTrustStrip extends StatelessWidget {
  const HomeTrustStrip({super.key});

  static const _items = [
    (Icons.verified_rounded, 'Genuine\nbrands'),
    (Icons.local_shipping_rounded, 'Fast\ndispatch'),
    (Icons.lock_rounded, 'Secure\npayments'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
      child: Row(
        children: [
          for (var i = 0; i < _items.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Row(
                children: [
                  Icon(
                    _items[i].$1,
                    size: AppIconSize.md,
                    color: c.accent,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      _items[i].$2,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.caption.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bulk-order promo: a deep brand-colour card with an illustrated pallet of
/// cartons on the right. The main CTA opens the bulk-quote form (which reaches
/// the team by email and WhatsApp); the chat chip opens WhatsApp directly.
class HomeBulkOrderCard extends StatelessWidget {
  const HomeBulkOrderCard({super.key});

  static const double _artWidth = 118;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final deep = Color.lerp(c.primary, Colors.black, 0.42)!;
    const onCard = Colors.white;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
      child: ClipRRect(
        borderRadius: AppRadius.xlAll,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [c.primary, deep],
            ),
          ),
          child: Stack(
            children: [
              // big faint ring for depth behind the art
              Positioned(
                right: -60,
                top: -50,
                child: Container(
                  width: 210,
                  height: 210,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                      width: 26,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.mdPlus),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 3,
                                ),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF8FD31D),
                                  borderRadius: AppRadius.pillAll,
                                ),
                                child: Text(
                                  'WHOLESALE PRICES',
                                  style: context.text.overline.copyWith(
                                    color: const Color(0xFF1E2A10),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.smd),
                              Text(
                                'Buying in bulk?',
                                style: context.text.h2.copyWith(color: onCard),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Dealer rates for farms, FPOs and contractors '
                                'on kits, pipes and fittings.',
                                style: context.text.bodySecondary.copyWith(
                                  color: onCard.withValues(alpha: 0.82),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(
                          width: _artWidth,
                          height: _artWidth,
                          child: BulkCratesArt(),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.mdPlus),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: _CardPill(
                            label: 'Get a quote',
                            icon: Icons.request_quote_rounded,
                            filled: true,
                            ink: deep,
                            onTap: () => showQuoteRequestSheet(context),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          flex: 2,
                          child: _CardPill(
                            label: 'Chat',
                            icon: Icons.chat_rounded,
                            filled: false,
                            ink: onCard,
                            onTap: () => openWhatsAppSupport(
                              context,
                              message:
                                  'Hi IrriKart, I would like a quote for a '
                                  'bulk order.',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// White (filled) or outlined pill button sized for the bulk card.
class _CardPill extends StatelessWidget {
  const _CardPill({
    required this.label,
    required this.icon,
    required this.filled,
    required this.ink,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final Color ink;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? ink : Colors.white;
    return Material(
      color: filled ? Colors.white : Colors.transparent,
      shape: StadiumBorder(
        side: filled
            ? BorderSide.none
            : BorderSide(color: Colors.white.withValues(alpha: 0.55)),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.smd,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: fg),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.label.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
