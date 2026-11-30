import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import 'common.dart';
import 'product_card.dart';

/// Layout breakpoints (logical px).
abstract final class Breakpoints {
  /// Window width from which navigation becomes a side rail.
  static const double medium = 840;

  /// Available content width from which a screen splits into two panes
  /// (filters + results, items + summary, gallery + details).
  static const double twoPane = 860;
}

/// Width from which the app switches to the desktop/tablet layout.
const double kWideBreakpoint = Breakpoints.medium;
const double kMaxContentWidth = 1480;

bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= kWideBreakpoint;

/// Centers [child] and caps its width (keeps UI readable on tablets/desktop/web).
class Constrain extends StatelessWidget {
  const Constrain({super.key, required this.maxWidth, required this.child});
  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
      );
}

/// A pushed route whose content is centered and width-capped.
Route<T> constrainedRoute<T>(Widget child, {double maxWidth = kMaxContentWidth}) {
  return MaterialPageRoute<T>(
    builder: (ctx) => ColoredBox(
      color: ctx.pal.bg,
      child: Constrain(maxWidth: maxWidth, child: child),
    ),
  );
}

/// Responsive product grid: column count follows the available width and the
/// row height is derived from the card width, so cards never overflow.
class ProductGridSliver extends StatelessWidget {
  const ProductGridSliver({
    super.key,
    required this.products,
    required this.heroPrefix,
    this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 24),
    this.animate = true,
  });
  final List<Product> products;
  final String heroPrefix;
  final EdgeInsets padding;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: padding,
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          const gap = 12.0;
          final w = constraints.crossAxisExtent;
          final scale = textScaleOf(context);
          // Big text needs wider cards: drop a column instead of clipping.
          final cols = math.max(scale > 1.4 ? 1 : 2, (w / (scale > 1.2 ? 420 : 360)).floor());
          final itemW = (w - gap * (cols - 1)) / cols;
          return SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: gap,
              crossAxisSpacing: gap,
              mainAxisExtent: cardHeightFor(itemW, scale),
            ),
            delegate: SliverChildBuilderDelegate(
              (_, i) {
                final card = ProductCard(product: products[i], heroPrefix: heroPrefix);
                // Only the first ~screenful animates; later cards appear instantly
                // so fast scrolling never pays for per-card opacity layers.
                return animate && i < 6
                    ? FadeSlideIn(key: ValueKey(products[i].id), index: i, child: card)
                    : card;
              },
              childCount: products.length,
              // Cards are cheap to rebuild; don't pin off-screen ones in memory.
              addAutomaticKeepAlives: false,
            ),
          );
        },
      ),
    );
  }
}
