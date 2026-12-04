import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../data.dart';
import '../models.dart';
import '../pricing.dart';
import '../state.dart';
import '../theme.dart';
import '../typography.dart';
import '../widgets/common.dart';
import '../widgets/header.dart';
import '../widgets/layout.dart';
import '../widgets/product_art.dart';
import '../widgets/product_card.dart';
import 'auth.dart';
import 'catalog.dart';
import 'checkout.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.product, required this.heroPrefix});
  final Product product;
  final String heroPrefix;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _variant = 0;

  @override
  void initState() {
    super.initState();
    // After the first frame, so other screens aren't notified mid-build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScope.of(context).markViewed(pr.id);
    });
  }

  /// The live catalogue entry, so a price or stock change shows at once.
  Product get pr => findProduct(widget.product.id) ?? widget.product;
  String get _heroTag => '${widget.heroPrefix}-art-${pr.id}';

  @override
  Widget build(BuildContext context) {
    CatalogScope.watch(context);
    final p = context.pal;
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.twoPane;
    return Scaffold(
      backgroundColor: p.bg,
      body: wide ? _wide(context) : _narrow(context),
      bottomNavigationBar: wide ? null : _bar(context),
    );
  }

  // ───────────────────────── Layouts ─────────────────────────

  Widget _narrow(BuildContext context) {
    final p = context.pal;
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: 340,
          backgroundColor: p.bg,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leadingWidth: 64,
          leading: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Center(
              child: RoundIconButton(
                  icon: Icons.arrow_back_rounded,
                  semanticLabel: 'Back',
                  onTap: () => Navigator.of(context).pop()),
            ),
          ),
          actions: [
            Center(
              child: RoundIconButton(
                  icon: Icons.ios_share_rounded,
                  semanticLabel: 'Share',
                  onTap: () => _share(context)),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: FavoriteButton(productId: pr.id, size: 40, bordered: true)),
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            collapseMode: CollapseMode.parallax,
            background: _Gallery(product: pr, heroTag: _heroTag),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
            child: _info(context),
          ),
        ),
        SliverToBoxAdapter(child: _similar(context)),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  Widget _wide(BuildContext context) {
    final p = context.pal;
    return SafeArea(
      child: Column(children: [
        const AppHeader(),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1480),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
                child: Column(children: [
                  Row(children: [
                    Pressable(
                      onTap: () => Navigator.of(context).pop(),
                      semanticLabel: 'Back to products',
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: p.border),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.arrow_back_rounded, size: 20, color: p.text),
                          const SizedBox(width: 10),
                          Text('Back to Products', style: AppText.bodyStrong),
                        ]),
                      ),
                    ),
                    const Spacer(),
                    RoundIconButton(
                        icon: Icons.share_outlined,
                        size: 44,
                        semanticLabel: 'Share',
                        onTap: () => _share(context)),
                    const SizedBox(width: 10),
                    PopupMenuButton<int>(
                      tooltip: 'More',
                      color: p.surface2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      onSelected: (v) {
                        if (v == 0) _share(context);
                        if (v == 1) {
                          Navigator.of(context).push(constrainedRoute(CatalogScreen(
                            category: null,
                            showBack: true,
                            initialBrand: pr.brand,
                            heroPrefix: 'brand-${pr.brand}',
                          )));
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 0, child: Text('Copy product details')),
                        PopupMenuItem(value: 1, child: Text('More from ${pr.brand}')),
                      ],
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: p.surface.withValues(alpha: 0.85),
                          shape: BoxShape.circle,
                          border: Border.all(color: p.border),
                        ),
                        child: Icon(Icons.more_horiz_rounded, color: p.text),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 18),
                  Expanded(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(
                        flex: 5,
                        child: _Gallery(product: pr, heroTag: _heroTag, wide: true),
                      ),
                      const SizedBox(width: 32),
                      Expanded(
                        flex: 6,
                        child: Column(children: [
                          Expanded(
                            child: ListView(
                              padding: const EdgeInsets.only(bottom: 16),
                              children: [
                                _info(context),
                                const SizedBox(height: 8),
                                _similar(context, pad: 0),
                              ],
                            ),
                          ),
                          _bar(context, card: true),
                        ]),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  // ───────────────────────── Pieces ─────────────────────────

  /// Straight to checkout with just this item; the cart is left untouched.
  Future<void> _buyNow(BuildContext context) async {
    final s = AppScope.of(context);
    if (s.auth.available && s.auth.user.value == null && !s.guestCheckout) {
      final ok = await openAuth(context, forCheckout: true);
      if (ok != true || !context.mounted) return;
    }
    if (!context.mounted) return;
    await Navigator.of(context).push(constrainedRoute<void>(
      CheckoutScreen(buyNow: CartLine(pr, _variant, 1)),
      maxWidth: 1000,
    ));
  }

  Future<void> _share(BuildContext context) async {
    final text = '${pr.title} — ${baht(pr.priceFor(_variant))} · Gadget Mobile';
    try {
      // Native share sheet (Android/iOS; Web Share API where the browser has it).
      await Share.share(text, subject: pr.title);
    } catch (_) {
      // Browsers/desktops without a share sheet: fall back to the clipboard.
      await Clipboard.setData(ClipboardData(text: text));
      if (context.mounted) {
        toast(context, 'Product details copied', icon: Icons.ios_share_rounded);
      }
    }
  }

  Widget _info(BuildContext context) {
    final p = context.pal;
    final price = pr.priceFor(_variant);
    final soldOut = pr.stock == 0;
    final lowStock = pr.stock > 0 && pr.stock <= 5;
    final specs = pr.specs.entries.toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        ConditionBadge(secondHand: pr.secondHand),
        const SizedBox(width: 8),
        Text('${pr.brand} · ${pr.category.singular}',
            style: TextStyle(color: p.muted, fontWeight: FontWeight.w600)),
      ]),
      const SizedBox(height: 12),
      Text(pr.title, style: AppText.headline),
      const SizedBox(height: 10),
      Row(children: [
        Icon(Icons.star_rounded, color: p.rating, size: 20),
        const SizedBox(width: 4),
        if (pr.reviews == 0)
          Text('No reviews yet', style: TextStyle(color: p.muted))
        else ...[
          Text(pr.rating.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w800)),
          Text('  (${pr.reviews} reviews)', style: TextStyle(color: p.muted)),
        ],
        const Spacer(),
        Icon(Icons.circle,
            size: 9,
            color: soldOut
                ? p.danger
                : lowStock
                    ? p.warning
                    : p.success),
        const SizedBox(width: 6),
        Text(
          soldOut
              ? 'Sold out'
              : lowStock
                  ? 'Only ${pr.stock} left'
                  : 'In stock',
          style: AppText.label.copyWith(
              color: soldOut
                  ? p.dangerText
                  : lowStock
                      ? p.warningText
                      : p.successText,
              fontWeight: FontWeight.w700),
        ),
      ]),
      const SizedBox(height: 18),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (c, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(a),
              child: c,
            ),
          ),
          child: Text(baht(price),
              key: ValueKey(price),
              style: TextStyle(
                  color: p.accent, fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -1)),
        ),
        if (pr.oldPrice != null) ...[
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(baht(pr.oldPrice! + pr.variants[_variant].delta),
                style: TextStyle(
                    color: p.muted, decoration: TextDecoration.lineThrough, fontSize: 15)),
          ),
          if (pr.discountPct != null) ...[
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: p.accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.accent.withValues(alpha: 0.4)),
                ),
                child: Text('-${pr.discountPct}%',
                    style: AppText.label.copyWith(color: p.accent)),
              ),
            ),
          ],
        ],
      ]),
      if (!soldOut) ...[
        const SizedBox(height: 12),
        Row(children: [
          Icon(Icons.local_shipping_outlined, size: 18, color: p.successText),
          const SizedBox(width: 8),
          Flexible(
            child: Text.rich(TextSpan(children: [
              TextSpan(text: 'Get it by ', style: AppText.body.copyWith(color: p.muted)),
              TextSpan(
                  text: deliveryBy(),
                  style: AppText.bodyStrong.copyWith(color: p.successText)),
              TextSpan(text: ' · free delivery', style: AppText.body.copyWith(color: p.muted)),
            ])),
          ),
        ]),
      ],
      Divider(height: 36, color: p.border),
      if (pr.variants.length > 1) ...[
        Text('Configuration',
            style: TextStyle(color: p.muted, fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (var i = 0; i < pr.variants.length; i++)
            _VariantChip(
              label: pr.variants[i].label,
              delta: pr.variants[i].delta,
              selected: i == _variant,
              onTap: () => setState(() => _variant = i),
            ),
        ]),
        const SizedBox(height: 22),
      ],
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < pr.chips.length; i++)
          SpecChip(pr.chips[i], icon: i < _chipIcons.length ? _chipIcons[i] : null),
      ]),
      const SizedBox(height: 20),
      // Delivery & warranty
      SurfaceCard(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: [
          _Perk(
              icon: Icons.local_shipping_rounded,
              title: 'Free insured delivery',
              body: 'Arrives in 2–3 business days · Express next day (${baht(kExpressFee)})'),
          Divider(height: 1, color: p.border, indent: 56),
          _Perk(
              icon: Icons.verified_user_rounded,
              title: pr.secondHand ? '90-day shop warranty' : 'Official warranty',
              body: pr.secondHand
                  ? 'Tested and certified by our technicians'
                  : 'Brand warranty with local service'),
          Divider(height: 1, color: p.border, indent: 56),
          const _Perk(
              icon: Icons.autorenew_rounded,
              title: '7-day easy return',
              body: 'Not happy? Send it back, no questions'),
        ]),
      ),
      const SizedBox(height: 22),
      Text(pr.description, style: TextStyle(color: p.muted, height: 1.55, fontSize: 15)),
      const SizedBox(height: 26),
      Semantics(
        header: true,
        child: Text('Specifications', style: AppText.titleSmall.copyWith(fontSize: 19)),
      ),
      const SizedBox(height: 12),
      Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.border),
        ),
        child: Column(children: [
          for (var i = 0; i < specs.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                border: i == 0 ? null : Border(top: BorderSide(color: p.border)),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 104,
                  child: Text(specs[i].key, style: TextStyle(color: p.muted, fontSize: 13.5)),
                ),
                Expanded(
                  child: Text(specs[i].value,
                      style: const TextStyle(fontWeight: FontWeight.w600, height: 1.3)),
                ),
              ]),
            ),
        ]),
      ),
    ]);
  }

  /// Same category, same brand first, then closest in price.
  List<Product> get _similarList {
    final list = kProducts.where((e) => e.category == pr.category && e.id != pr.id).toList()
      ..sort((a, b) {
        final brand = (b.brand == pr.brand ? 1 : 0).compareTo(a.brand == pr.brand ? 1 : 0);
        if (brand != 0) return brand;
        return (a.price - pr.price).abs().compareTo((b.price - pr.price).abs());
      });
    return list.take(8).toList(growable: false);
  }

  Widget _similar(BuildContext context, {double pad = 16}) {
    final list = _similarList;
    if (list.isEmpty) return const SizedBox.shrink();
    const w = 190.0;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: pad),
          child: Semantics(
            header: true,
            child: Text('You may also like', style: AppText.titleSmall.copyWith(fontSize: 19)),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: cardHeightFor(w, textScaleOf(context)),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: pad),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => SizedBox(
              width: w,
              child: ProductCard(product: list[i], heroPrefix: 'sim-${pr.id}'),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _bar(BuildContext context, {bool card = false}) {
    final p = context.pal;
    final s = AppScope.of(context);
    final price = pr.priceFor(_variant);
    final soldOut = pr.stock == 0;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: card ? BorderRadius.circular(22) : null,
        border: card ? Border.all(color: p.border) : Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
        bottom: !card,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Total', style: TextStyle(color: p.muted, fontSize: 12)),
                Text(baht(price), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: PrimaryButton(
                label: 'Add to Cart',
                filled: false,
                leading: Icon(Icons.shopping_cart_outlined, size: 20, color: p.text),
                onTap: soldOut
                    ? null
                    : () {
                        s.add(pr, _variant);
                        toast(context, 'Added to cart',
                            actionLabel: 'View cart',
                            onAction: () {
                              s.tab.value = 3;
                              Navigator.of(context).popUntil((r) => r.isFirst);
                            });
                      },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PrimaryButton(
                label: 'Buy now',
                leading: Icon(Icons.bolt_rounded, size: 21, color: p.onAccent),
                onTap: soldOut
                    ? null
                    // Straight to checkout with just this item; the cart is untouched.
                    : () => _buyNow(context),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

const _chipIcons = [
  Icons.memory_rounded,
  Icons.developer_board_rounded,
  Icons.sd_storage_rounded,
  Icons.desktop_windows_outlined,
];

class _Perk extends StatelessWidget {
  const _Perk({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title, body;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Icon(icon, color: p.accent, size: 22),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            const SizedBox(height: 2),
            Text(body, style: TextStyle(color: p.muted, fontSize: 12.5, height: 1.3)),
          ]),
        ),
      ]),
    );
  }
}

class _VariantChip extends StatelessWidget {
  const _VariantChip({required this.label, required this.delta, required this.selected, required this.onTap});
  final String label;
  final int delta;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final sub = delta == 0 ? 'Base' : '+${baht(delta)}';
    return Pressable(
      onTap: onTap,
      toggled: selected,
      semanticLabel: '$label, ${delta == 0 ? 'base price' : 'plus ${baht(delta)}'}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        constraints: const BoxConstraints(minWidth: 96),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: selected ? kBrandGradient : null,
          color: selected ? null : p.surface,
          border: Border.all(
              color: selected ? Colors.white.withValues(alpha: 0.25) : p.border,
              width: 1.2),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: AppText.bodyStrong
                    .copyWith(fontWeight: kExtraBold, color: selected ? Colors.white : p.text)),
            const SizedBox(height: 2),
            Text(sub,
                style: AppText.caption.copyWith(
                    color: selected ? Colors.white.withValues(alpha: 0.85) : p.muted)),
          ]),
          if (selected) ...[
            const SizedBox(width: 14),
            Icon(Icons.check_circle_rounded, size: 22, color: Colors.white.withValues(alpha: 0.9)),
          ],
        ]),
      ),
    );
  }
}

/// Main product photo. With several photos it swipes (or drags with a mouse)
/// and shows tappable thumbnails; with one or none it is just the hero image.
class _Gallery extends StatefulWidget {
  const _Gallery({required this.product, required this.heroTag, this.wide = false});
  final Product product;
  final String heroTag;

  /// Desktop layout: rounded framed image with badge + heart overlay, and a
  /// thumbnail strip underneath. Otherwise: edge-to-edge with overlay thumbs.
  final bool wide;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int i) => _controller.animateToPage(i,
      duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);

  Widget _pages(Product pr, int count) {
    if (count <= 1) {
      return Hero(tag: widget.heroTag, child: ProductArt(product: pr));
    }
    return PageView.builder(
      controller: _controller,
      itemCount: count,
      onPageChanged: (i) => setState(() => _index = i),
      itemBuilder: (_, i) {
        final art = ProductArt(product: pr, imageIndex: i);
        return i == 0 ? Hero(tag: widget.heroTag, child: art) : art;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pr = widget.product;
    final p = context.pal;
    final count = pr.images.length;

    if (widget.wide) {
      const maxThumbs = 5;
      final extra = count - maxThumbs;
      final shown = count > maxThumbs ? maxThumbs : count;
      return Column(children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: p.accent.withValues(alpha: 0.35)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(fit: StackFit.expand, children: [
              _pages(pr, count),
              if (pr.featured)
                const Positioned(
                  left: 16,
                  top: 16,
                  child: ConditionBadge(secondHand: false, bestSeller: true),
                ),
              Positioned(
                right: 12,
                top: 12,
                child: FavoriteButton(productId: pr.id, size: 44, bordered: true),
              ),
            ]),
          ),
        ),
        if (count > 1) ...[
          const SizedBox(height: 14),
          SizedBox(
            height: 84,
            child: Row(children: [
              for (var i = 0; i < shown; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: _Thumb(product: pr, index: i, selected: i == _index, onTap: () => _go(i))),
              ],
              if (extra > 0) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Pressable(
                    onTap: () => _go(maxThumbs),
                    child: Container(
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.border),
                      ),
                      alignment: Alignment.center,
                      child: Text('+$extra', style: AppText.titleSmall),
                    ),
                  ),
                ),
              ],
            ]),
          ),
        ],
      ]);
    }

    if (count <= 1) return _pages(pr, count);
    return Stack(fit: StackFit.expand, children: [
      _pages(pr, count),
      Positioned(
        left: 12,
        right: 12,
        bottom: 12,
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < count; i++)
              SizedBox(
                width: 56,
                height: 46,
                child: _Thumb(product: pr, index: i, selected: i == _index, onTap: () => _go(i)),
              ),
          ],
        ),
      ),
    ]);
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.product, required this.index, required this.selected, required this.onTap});
  final Product product;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? p.accent : p.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Opacity(
          opacity: selected ? 1 : 0.75,
          child: ProductArt(product: product, imageIndex: index, decodeWidth: 240),
        ),
      ),
    );
  }
}