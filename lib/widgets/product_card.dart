import 'package:flutter/material.dart';

import '../models.dart';
import '../screens/detail.dart';
import '../state.dart';
import '../theme.dart';
import '../typography.dart';
import 'common.dart';
import 'layout.dart';
import 'product_art.dart';

/// Image area height follows the card width (desktop ~180-200, tablet ~160-180,
/// phone ~140-160) so every card in a grid has the same, compact picture area.
const double kCardWideAt = 260;
double cardImageHeight(double width) => (width * 0.54).clamp(140.0, 224.0);

/// Text/price/button area. The price row holds a labelled button on wide cards
/// and a compact icon button on phones. [textScale] (the OS text scale, 1 =
/// default) lets cards grow so large text is never clipped.
double cardBodyFor(double width, [double textScale = 1]) {
  final base = width >= kCardWideAt ? 150.0 : 160.0;
  final extra = textScale > 1 ? (textScale - 1) * 0.9 : 0.0;
  return base * (1 + extra);
}

double cardHeightFor(double width, [double textScale = 1]) =>
    cardImageHeight(width) + cardBodyFor(width, textScale);

/// Current OS text scale as a plain multiplier (1.0 = default).
double textScaleOf(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(16) / 16;

void openProduct(BuildContext context, Product product, String heroPrefix) {
  Navigator.of(context).push(PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 380),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (ctx, __, ___) => ColoredBox(
      color: ctx.pal.bg,
      child: Constrain(
        maxWidth: 1100,
        child: ProductDetailScreen(product: product, heroPrefix: heroPrefix),
      ),
    ),
    transitionsBuilder: (_, anim, __, child) => FadeTransition(
      opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
      child: child,
    ),
  ));
}

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, required this.heroPrefix});
  final Product product;
  final String heroPrefix;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = AppScope.of(context);
    final soldOut = product.stock == 0;
    final specs = product.chips.take(3).join(' · ');

    void add() {
      s.add(product, 0);
      toast(
        context,
        'Added to cart',
        actionLabel: 'View cart',
        onAction: () => s.tab.value = 3,
      );
    }

    Widget cartButton({required bool expand, required bool compact}) {
      final label = soldOut ? 'Sold out' : 'Add to cart';
      if (compact) {
        return Pressable(
          onTap: soldOut ? null : add,
          semanticLabel: soldOut ? '${product.title} is sold out' : 'Add ${product.title} to cart',
          minSize: 48,
          focusRadius: 12,
          child: Opacity(
            opacity: soldOut ? 0.45 : 1,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: p.accent2,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                soldOut ? Icons.block_rounded : Icons.add_shopping_cart_rounded,
                size: 20,
                color: p.onAccent,
              ),
            ),
          ),
        );
      }
      return Pressable(
        onTap: soldOut ? null : add,
        semanticLabel: soldOut ? '${product.title} is sold out' : 'Add ${product.title} to cart',
        child: Opacity(
          opacity: soldOut ? 0.45 : 1,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.accent2,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shopping_cart_outlined, size: 17, color: p.onAccent),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.buttonSmall.copyWith(color: p.onAccent),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget priceBlock() => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                baht(product.price),
                style: AppText.price,
              ),
              if (product.oldPrice != null) ...[
                const SizedBox(width: 7),
                Text(
                  baht(product.oldPrice!),
                  style: AppText.priceOld.copyWith(color: p.muted, decorationColor: p.muted),
                ),
              ],
            ],
          ),
        );

    return Pressable(
      scale: 0.985,
      semanticLabel: '${product.title}, ${baht(product.price)}'
          '${product.oldPrice != null ? ', was ${baht(product.oldPrice!)}' : ''}'
          '${product.reviews == 0 ? ', new' : ', rated ${product.rating.toStringAsFixed(1)} of 5'}'
          '${soldOut ? ', sold out' : product.stock <= 5 ? ', only ${product.stock} left' : ''}'
          '. Open details',
      focusRadius: 20,
      onTap: () => openProduct(context, product, heroPrefix),
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= kCardWideAt;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(children: [
                SizedBox(
                  height: cardImageHeight(c.maxWidth),
                  width: double.infinity,
                  child: Hero(
                    tag: '$heroPrefix-art-${product.id}',
                    child: ProductArt(product: product, contained: true),
                  ),
                ),
                Positioned(
                  left: 10,
                  top: 10,
                  child: ConditionBadge(
                    secondHand: product.secondHand,
                    discount: product.discountPct,
                    bestSeller: product.featured,
                  ),
                ),
                Positioned(right: 2, top: 2, child: FavoriteButton(productId: product.id)),
              ]),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.productName,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        specs,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(color: p.muted),
                      ),
                      const SizedBox(height: 4),
                      _MetaLine(product: product),
                      const Spacer(),
                      Row(children: [
                        Expanded(child: priceBlock()),
                        const SizedBox(width: 8),
                        cartButton(expand: false, compact: !wide),
                      ]),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.productId, this.size = 36, this.bordered = false});
  final String productId;
  final double size;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = context.pal;
    return ValueListenableBuilder<Set<String>>(
      valueListenable: s.favorites,
      builder: (_, favs, __) {
        final on = favs.contains(productId);
        final reduce = MediaQuery.disableAnimationsOf(context);
        return Pressable(
          onTap: () => s.toggleFavorite(productId),
          semanticLabel: on ? 'Remove from wishlist' : 'Add to wishlist',
          toggled: on,
          minSize: 48, // visual stays [size]; hit area is 48dp
          focusRadius: size,
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: bordered
                ? BoxDecoration(
                    color: p.surface.withValues(alpha: 0.85),
                    shape: BoxShape.circle,
                    border: Border.all(color: p.border),
                  )
                : BoxDecoration(
                    // Subtle disc keeps the heart visible over any photo.
                    color: p.surface.withValues(alpha: 0.7),
                    shape: BoxShape.circle,
                  ),
            child: AnimatedSwitcher(
              duration: reduce ? Duration.zero : const Duration(milliseconds: 250),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Icon(
                on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                key: ValueKey(on),
                size: size * 0.55,
                color: on ? p.heart : p.text,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// "★ 4.7 (57) · Only 3 left" — rating plus a stock warning when it matters.
/// One line, so every card in a grid keeps the same height.
class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final low = product.stock > 0 && product.stock <= 5;
    final soldOut = product.stock == 0;
    final base = AppText.caption.copyWith(color: p.muted);
    return ExcludeSemantics(
      child: Text.rich(
        TextSpan(style: base, children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Icon(Icons.star_rounded, size: 15, color: p.rating),
          ),
          if (product.reviews == 0)
            TextSpan(text: ' New', style: base.copyWith(color: p.text, fontWeight: kBold))
          else ...[
            TextSpan(
                text: ' ${product.rating.toStringAsFixed(1)}',
                style: base.copyWith(color: p.text, fontWeight: kBold)),
            TextSpan(text: ' (${product.reviews})'),
          ],
          if (low || soldOut)
            TextSpan(
              text: soldOut ? ' · Sold out' : ' · Only ${product.stock} left',
              style: base.copyWith(
                  color: soldOut ? p.dangerText : p.warningText, fontWeight: kBold),
            ),
        ]),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
