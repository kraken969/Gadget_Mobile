import 'package:flutter/material.dart';

import '../data.dart';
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
double cardImageHeight(double width) => (width * 0.6).clamp(140.0, 200.0);

/// Text/price/button area. Cards >= 260px wide put price and button on one row.
///
/// [textScale] (from `MediaQuery.textScalerOf(context).scale(1)`) lets cards
/// grow with the user's font size instead of clipping or capping the scale.
double cardBodyFor(double width, [double textScale = 1]) {
  final base = width >= kCardWideAt ? 168.0 : 206.0;
  // ~70% of the body is text; the rest (button, paddings) stays fixed.
  return base * (1 + (textScale - 1).clamp(0.0, 1.0) * 0.7);
}

double cardHeightFor(double width, [double textScale = 1]) =>
    cardImageHeight(width) + cardBodyFor(width, textScale);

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
      toast(context, 'Added to cart');
    }

    Widget cartButton({required bool expand}) => Pressable(
          onTap: soldOut ? null : add,
          child: Opacity(
            opacity: soldOut ? 0.45 : 1,
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: kBrandGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.shopping_cart_outlined, size: 17, color: Colors.white),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      soldOut ? 'Sold out' : 'Add to Cart',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.buttonSmall.copyWith(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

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
                Positioned(right: 6, top: 6, child: FavoriteButton(productId: product.id)),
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
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(color: p.muted),
                      ),
                      const Spacer(),
                      if (wide)
                        Row(children: [
                          Expanded(child: priceBlock()),
                          const SizedBox(width: 8),
                          cartButton(expand: false),
                        ])
                      else ...[
                        priceBlock(),
                        const SizedBox(height: 10),
                        cartButton(expand: true),
                      ],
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
        final btn = Pressable(
          onTap: () => s.toggleFavorite(productId),
          semanticLabel: on ? 'Remove from wishlist' : 'Add to wishlist',
          toggled: on,
          minTapSize: 48,
          focusRadius: size / 2,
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
                : null,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Icon(
                on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                key: ValueKey(on),
                size: size * 0.55,
                color: on ? const Color(0xFFFB7185) : Colors.white70,
              ),
            ),
          ),
        );
        return btn;
      },
    );
  }
}

/// Convenience for screens that need a product list from ids.
List<Product> productsFor(Iterable<String> ids) => [for (final id in ids) productById(id)];
