import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_art.dart';
import '../widgets/product_card.dart';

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

  Product get pr => widget.product;
  String get _heroTag => '${widget.heroPrefix}-art-${pr.id}';

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final wide = MediaQuery.sizeOf(context).width >= 860;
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
                  icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop()),
            ),
          ),
          actions: [
            Center(
              child: RoundIconButton(icon: Icons.ios_share_rounded, onTap: () => _share(context)),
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
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          flex: 5,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 12, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                RoundIconButton(
                    icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop()),
                const Spacer(),
                RoundIconButton(icon: Icons.ios_share_rounded, onTap: () => _share(context)),
                const SizedBox(width: 8),
                FavoriteButton(productId: pr.id, size: 40, bordered: true),
              ]),
              const SizedBox(height: 16),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: p.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _Gallery(product: pr, heroTag: _heroTag),
                ),
              ),
            ]),
          ),
        ),
        Expanded(
          flex: 6,
          child: Column(children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 24, 24, 16),
                children: [_info(context), const SizedBox(height: 8), _similar(context, pad: 0)],
              ),
            ),
            _bar(context),
          ]),
        ),
      ]),
    );
  }

  // ───────────────────────── Pieces ─────────────────────────

  void _share(BuildContext context) {
    Clipboard.setData(ClipboardData(
        text: '${pr.title} — ${baht(pr.priceFor(_variant))} · Gadget Mobile'));
    toast(context, 'Product details copied', icon: Icons.ios_share_rounded);
  }

  Widget _info(BuildContext context) {
    final p = context.pal;
    final price = pr.priceFor(_variant);
    final soldOut = pr.stock == 0;
    final specs = pr.specs.entries.toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        ConditionBadge(secondHand: pr.secondHand, discount: pr.discountPct),
        const SizedBox(width: 8),
        Text('${pr.brand} · ${pr.category.singular}',
            style: TextStyle(color: p.muted, fontWeight: FontWeight.w600)),
      ]),
      const SizedBox(height: 12),
      Text(pr.title,
          style: const TextStyle(
              fontSize: 26, fontWeight: FontWeight.w800, height: 1.15, letterSpacing: -0.6)),
      const SizedBox(height: 10),
      Row(children: [
        const Icon(Icons.star_rounded, color: Color(0xFFFBBF24), size: 20),
        const SizedBox(width: 4),
        Text(pr.rating.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w800)),
        Text('  (${pr.reviews} reviews)', style: TextStyle(color: p.muted)),
        const Spacer(),
        Icon(Icons.circle, size: 9, color: soldOut ? const Color(0xFFEF4444) : kGreen),
        const SizedBox(width: 6),
        Text(
          soldOut ? 'Sold out' : 'In stock · ${pr.stock} left',
          style: TextStyle(
              color: soldOut ? const Color(0xFFEF4444) : kGreen,
              fontWeight: FontWeight.w700,
              fontSize: 13),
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
        ],
      ]),
      const SizedBox(height: 22),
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
      Wrap(spacing: 8, runSpacing: 8, children: [for (final c in pr.chips) SpecChip(c)]),
      const SizedBox(height: 20),
      // Delivery & warranty
      SurfaceCard(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: [
          _Perk(
              icon: Icons.local_shipping_rounded,
              title: 'Free insured delivery',
              body: 'Arrives in 2–3 business days · Express next day'),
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
      const Text('Specifications', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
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

  Widget _similar(BuildContext context, {double pad = 16}) {
    final list = kProducts.where((e) => e.category == pr.category && e.id != pr.id).take(6).toList();
    if (list.isEmpty) return const SizedBox.shrink();
    const w = 190.0;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: pad),
          child: const Text('You may also like',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: cardHeightFor(w, MediaQuery.textScalerOf(context).scale(1)),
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

  Widget _bar(BuildContext context) {
    final p = context.pal;
    final s = AppScope.of(context);
    final price = pr.priceFor(_variant);
    final soldOut = pr.stock == 0;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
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
                label: 'Add to cart',
                filled: false,
                onTap: soldOut
                    ? null
                    : () {
                        s.add(pr, _variant);
                        toast(context, 'Added to cart');
                      },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PrimaryButton(
                label: 'Buy now',
                onTap: soldOut
                    ? null
                    : () {
                        s.add(pr, _variant);
                        s.tab.value = 3;
                        Navigator.of(context).popUntil((r) => r.isFirst);
                      },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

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
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: selected ? p.accent.withValues(alpha: 0.14) : p.surface,
          border: Border.all(color: selected ? p.accent : p.border, width: selected ? 1.6 : 1),
        ),
        child: Column(children: [
          Text(label,
              style: TextStyle(fontWeight: FontWeight.w800, color: selected ? p.accent : p.text)),
          Text(delta == 0 ? 'Base' : '+${baht(delta)}',
              style: TextStyle(color: p.muted, fontSize: 12)),
        ]),
      ),
    );
  }
}

/// Main product photo. With several photos it swipes (or drags with a mouse)
/// and shows tappable thumbnails; with one or none it is just the hero image.
class _Gallery extends StatefulWidget {
  const _Gallery({required this.product, required this.heroTag});
  final Product product;
  final String heroTag;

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

  @override
  Widget build(BuildContext context) {
    final pr = widget.product;
    final count = pr.images.length;
    if (count <= 1) {
      return Hero(tag: widget.heroTag, child: ProductArt(product: pr));
    }
    final p = context.pal;
    return Stack(fit: StackFit.expand, children: [
      PageView.builder(
        controller: _controller,
        itemCount: count,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (_, i) {
          final art = ProductArt(product: pr, imageIndex: i);
          return i == 0 ? Hero(tag: widget.heroTag, child: art) : art;
        },
      ),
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
              Pressable(
                onTap: () => _controller.animateToPage(i,
                    duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 46,
                  height: 46,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: i == _index ? p.accent : Colors.white38,
                      width: i == _index ? 2 : 1,
                    ),
                  ),
                  child: Opacity(
                    opacity: i == _index ? 1 : 0.7,
                    child: ProductArt(product: pr, imageIndex: i),
                  ),
                ),
              ),
          ],
        ),
      ),
    ]);
  }
}
