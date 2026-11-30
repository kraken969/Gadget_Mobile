import 'dart:async';

import 'package:flutter/material.dart';

import '../auth.dart';
import '../data.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../typography.dart';
import '../widgets/common.dart';
import '../widgets/layout.dart';
import '../widgets/product_art.dart';
import '../widgets/product_card.dart';
import 'catalog.dart';
import 'orders.dart';
import 'shell.dart' show UserAvatar;

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = context.pal;
    final fresh = kProducts.reversed.take(6).toList();
    final deals = kProducts.where((e) => e.discountPct != null).toList()
      ..sort((a, b) => b.discountPct!.compareTo(a.discountPct!));
    final wide = isWide(context);

    return Scaffold(
      backgroundColor: p.bg,
      body: Container(
        decoration: BoxDecoration(
          gradient: p == Palette.dark
              ? const RadialGradient(
                  center: Alignment(0.9, -1.1),
                  radius: 1.1,
                  colors: [Color(0x336D28D9), Color(0x00080618)],
                )
              : null,
        ),
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            cacheExtent: 600,
            slivers: [
              SliverToBoxAdapter(child: _TopBar(wide: wide)),
              const SliverToBoxAdapter(child: _ActiveOrderBanner()),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
              const SliverToBoxAdapter(child: _HeroCarousel()),
              const SliverToBoxAdapter(child: SizedBox(height: 26)),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: _SectionTitle('Shop by Category'),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 14)),
              const SliverToBoxAdapter(child: _CategoryRow()),
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
              const _FeaturedSection(),
              if (deals.isNotEmpty) ...[
                const SliverToBoxAdapter(child: SizedBox(height: 28)),
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: SectionHeader(title: 'Hot deals', subtitle: 'Limited-time price drops'),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 14)),
                SliverToBoxAdapter(child: _HRow(products: deals, prefix: 'home-deal')),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: SectionHeader(title: 'Shop by brand'),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              SliverToBoxAdapter(child: _BrandRow()),
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: SectionHeader(title: 'Just landed', subtitle: 'Fresh in the last few weeks'),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 14)),
              SliverToBoxAdapter(child: _HRow(products: fresh, prefix: 'home-new')),
              SliverToBoxAdapter(
                child: ValueListenableBuilder<List<String>>(
                  valueListenable: s.recent,
                  builder: (_, ids, __) {
                    if (ids.isEmpty) return const SizedBox.shrink();
                    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const SizedBox(height: 28),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: SectionHeader(title: 'Recently viewed'),
                      ),
                      const SizedBox(height: 14),
                      _HRow(products: [for (final id in ids) productById(id)], prefix: 'home-recent'),
                    ]);
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
              const SliverToBoxAdapter(child: _TrustRow()),
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(children: [
      Expanded(
        child: Text(text,
            style: AppText.title),
      ),
      if (action != null)
        Pressable(
          onTap: onAction,
          child: Row(children: [
            Text(action!,
                style: AppText.bodyStrong.copyWith(color: p.accent)),
            const SizedBox(width: 4),
            Icon(Icons.arrow_forward_rounded, size: 17, color: p.accent),
          ]),
        ),
    ]);
  }
}

void _openSearch(BuildContext context) {
  Navigator.of(context).push(constrainedRoute(
    const CatalogScreen(category: null, autofocus: true, showBack: true, heroPrefix: 'search'),
  ));
}

/// Wide: search + bell + cart + avatar. Phone: logo and title with the same actions,
/// the search field sits underneath.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.wide});
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = AppScope.of(context);

    final actions = Row(mainAxisSize: MainAxisSize.min, children: [
      ValueListenableBuilder<List<Order>>(
        valueListenable: s.orders,
        builder: (context, orders, _) {
          final n = orders.where((o) => o.isActive).length;
          return _BarIcon(
            icon: Icons.notifications_none_rounded,
            count: n,
            onTap: () {
              if (n == 0) {
                toast(context, 'You are all caught up');
              } else {
                final o = orders.firstWhere((o) => o.isActive);
                openOrder(context, o.id);
              }
            },
          );
        },
      ),
      const SizedBox(width: 6),
      ValueListenableBuilder<List<CartLine>>(
        valueListenable: s.cart,
        builder: (_, __, ___) => _BarIcon(
          icon: Icons.shopping_cart_outlined,
          count: s.cartCount,
          onTap: () => s.tab.value = 3,
        ),
      ),
      if (wide) ...[
        const SizedBox(width: 10),
        ValueListenableBuilder<AppUser?>(
          valueListenable: s.auth.user,
          builder: (_, user, __) => Pressable(
            onTap: () => s.tab.value = 4,
            child: UserAvatar(user: user, size: 44),
          ),
        ),
      ] else ...[
        const SizedBox(width: 6),
        ValueListenableBuilder<ThemeMode>(
          valueListenable: s.themeMode,
          builder: (_, mode, __) => _BarIcon(
            icon: mode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            onTap: s.toggleTheme,
          ),
        ),
      ],
    ]);

    if (wide) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
        child: Row(children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: _SearchBar(onTap: () => _openSearch(context)),
              ),
            ),
          ),
          const SizedBox(width: 16),
          actions,
        ]),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 0),
      child: Column(children: [
        Row(children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF8B5CF6), Color(0xFF4F46E5)],
              ),
            ),
            child: const Text('GM',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text('Gadget Mobile',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
          ),
          actions,
        ]),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: _SearchBar(onTap: () => _openSearch(context)),
        ),
      ]),
    );
  }
}

class _BarIcon extends StatelessWidget {
  const _BarIcon({required this.icon, required this.onTap, this.count = 0});
  final IconData icon;
  final VoidCallback onTap;
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: Badge(
            isLabelVisible: count > 0,
            label: Text('$count'),
            backgroundColor: kRed,
            textColor: Colors.white,
            child: Icon(icon, size: 26, color: p.text),
          ),
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: onTap,
      scale: 0.99,
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border),
        ),
        child: Row(children: [
          Icon(Icons.search_rounded, color: p.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Search laptops, phones, brands…',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body.copyWith(color: p.muted, fontSize: 15)),
          ),
        ]),
      ),
    );
  }
}

// ───────────────────────── Hero banner ─────────────────────────

class _Banner {
  const _Banner(this.title, this.subtitle, this.cta, this.laptopId, this.phoneId, this.tab);
  final String title, subtitle, cta, laptopId, phoneId;
  final int tab;
}

class _HeroCarousel extends StatefulWidget {
  const _HeroCarousel();

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  static const _banners = [
    _Banner('Upgrade Your\nTech Life', 'Best devices. Better price.', 'Shop Now', 'macbook-pro-m5-pro',
        'iphone-18-pro-max', 1),
    _Banner('Flagship phones,\nsmarter prices', 'Save up to ฿5,000 on select models.', 'Shop phones',
        'macbook-pro-m5-pro', 'iphone-18-pro-max', 2),
    _Banner('Business laptops\nfrom ฿15,900', 'Built for work. Warranty included.', 'Shop laptops',
        'thinkpad-t14', 'iphone-18-pro-max', 1),
  ];

  late final PageController _controller = PageController();
  final _page = ValueNotifier<int>(0);
  Timer? _timer;
  bool _tickerOn = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // False while the Home tab is hidden behind another tab.
    _tickerOn = TickerMode.of(context);
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      // Skip autoplay work when this tab isn't visible.
      if (!_tickerOn || !_controller.hasClients) return;
      if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
      final next = (_page.value + 1) % _banners.length;
      _controller.animateToPage(next,
          duration: const Duration(milliseconds: 600), curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 820;
      final height = wide ? 300.0 : 224.0;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(
          height: height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(children: [
              PageView.builder(
                controller: _controller,
                itemCount: _banners.length,
                onPageChanged: (i) => _page.value = i,
                itemBuilder: (_, i) => _BannerCard(banner: _banners[i], wide: wide),
              ),
              Positioned(
                left: wide ? 34 : 20,
                bottom: wide ? 22 : 14,
                child: ValueListenableBuilder<int>(
                  valueListenable: _page,
                  builder: (_, cur, __) => Row(children: [
                    for (var i = 0; i < _banners.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.only(right: 6),
                        width: cur == i ? 22 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: cur == i ? Colors.white : Colors.white38,
                        ),
                      ),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      );
    });
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.banner, required this.wide});
  final _Banner banner;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final b = banner;
    final laptop = productById(b.laptopId);
    final phone = productById(b.phoneId);
    return Pressable(
      scale: 0.99,
      onTap: () => s.tab.value = b.tab,
      child: Stack(fit: StackFit.expand, children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2E1BB8), Color(0xFF5B21D6), Color(0xFF9B30E8)],
            ),
          ),
        ),
        const Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(isComplex: true, willChange: false, painter: _RingsPainter()),
          ),
        ),
        // Device art, right side.
        Positioned(
          right: wide ? 40 : 12,
          top: wide ? 26 : 22,
          bottom: wide ? 26 : 22,
          width: wide ? 420 : 120,
          child: Stack(children: [
            if (wide)
              Positioned(
                left: 0,
                top: 14,
                bottom: 14,
                width: 290,
                child: _ArtCard(product: laptop),
              ),
            Positioned(
              right: wide ? 0 : 6,
              top: 0,
              bottom: 0,
              width: wide ? 140 : 96,
              child: _ArtCard(product: phone, tilt: true),
            ),
          ]),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(wide ? 34 : 20, wide ? 24 : 16, wide ? 470 : 128, wide ? 42 : 30),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(10, 5, 10, 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('Gadget Mobile',
                      style: TextStyle(
                          color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
                  SizedBox(width: 5),
                  Icon(Icons.verified_rounded, size: 15, color: Color(0xFF60A5FA)),
                ]),
              ),
              const SizedBox(height: 12),
              Text(b.title,
                  maxLines: 2,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: wide ? 38 : 21,
                      height: 1.12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6)),
              const SizedBox(height: 6),
              Text(b.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: wide ? 18 : 13.5)),
              SizedBox(height: wide ? 18 : 12),
              Container(
                padding: EdgeInsets.symmetric(horizontal: wide ? 22 : 16, vertical: wide ? 12 : 9),
                decoration: BoxDecoration(
                  color: const Color(0xFF5B21D6),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(b.cta,
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: wide ? 16 : 13.5)),
                  const SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, size: wide ? 19 : 16, color: Colors.white),
                ]),
              ),
            ],
          ),
          ),
        ),
      ]),
    );
  }
}

class _ArtCard extends StatelessWidget {
  const _ArtCard({required this.product, this.tilt = false});
  final Product product;
  final bool tilt;

  @override
  Widget build(BuildContext context) {
    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 1.2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: ProductArt(product: product),
      ),
    );
    return tilt ? Transform.rotate(angle: 0.06, child: card) : card;
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = Colors.white.withValues(alpha: 0.16);
    final c = Offset(size.width * 0.72, size.height * 0.62);
    for (var i = 0; i < 3; i++) {
      canvas.drawOval(
        Rect.fromCenter(
            center: c, width: size.width * (0.52 + i * 0.16), height: size.height * (0.9 + i * 0.28)),
        paint..color = Colors.white.withValues(alpha: 0.15 - i * 0.04),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ───────────────────────── Shop by category ─────────────────────────

class _Cat {
  const _Cat(this.label, this.icon, this.run, {this.letter});
  final String label;
  final IconData icon;
  final String? letter;
  final void Function(BuildContext, AppState) run;
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow();

  @override
  Widget build(BuildContext context) {
    final brands = kBrands.take(5).toList();
    final cats = <_Cat>[
      _Cat('Laptops', Icons.laptop_mac_rounded, (c, s) => s.tab.value = 1),
      _Cat('Phones', Icons.smartphone_rounded, (c, s) => s.tab.value = 2),
      for (final b in brands)
        _Cat(b, Icons.sell_outlined, letter: b.isEmpty ? '?' : b[0].toUpperCase(), (c, s) {
          Navigator.of(c).push(constrainedRoute(
            CatalogScreen(category: null, showBack: true, initialBrand: b, heroPrefix: 'cat-$b'),
          ));
        }),
      _Cat('More', Icons.apps_rounded, (c, s) => _openSearch(c)),
    ];
    final s = AppScope.of(context);
    return LayoutBuilder(builder: (context, c) {
      const pad = 16.0;
      final inner = c.maxWidth - pad * 2;
      if (inner >= 760) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: pad),
          child: Row(children: [
            for (var i = 0; i < cats.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(child: _CatTile(cat: cats[i], state: s)),
            ],
          ]),
        );
      }
      return SizedBox(
        height: 92,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: pad),
          itemCount: cats.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) => SizedBox(width: 96, child: _CatTile(cat: cats[i], state: s)),
        ),
      );
    });
  }
}

class _CatTile extends StatelessWidget {
  const _CatTile({required this.cat, required this.state});
  final _Cat cat;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      onTap: () => cat.run(context, state),
      child: Container(
        height: 92,
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          SizedBox(
            height: 34,
            child: cat.letter != null
                ? Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: p.accent.withValues(alpha: 0.16),
                    ),
                    child: Text(cat.letter!,
                        style: TextStyle(
                            color: p.accent, fontWeight: FontWeight.w800, fontSize: 17)),
                  )
                : Icon(cat.icon, size: 32, color: p.accent),
          ),
          const SizedBox(height: 9),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(cat.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(fontSize: 13)),
          ),
        ]),
      ),
    );
  }
}

// ───────────────────────── Featured products ─────────────────────────

enum _Sort { featured, priceLow, priceHigh }

class _FeaturedSection extends StatefulWidget {
  const _FeaturedSection();

  @override
  State<_FeaturedSection> createState() => _FeaturedSectionState();
}

class _FeaturedSectionState extends State<_FeaturedSection> {
  Category? _cat; // null = All
  _Sort _sort = _Sort.featured;

  List<Product> get _list {
    final List<Product> base;
    if (_cat == null) {
      base = kProducts.where((e) => e.featured).toList();
    } else {
      base = kProducts.where((e) => e.category == _cat).toList();
      base.sort((a, b) => (b.featured ? 1 : 0).compareTo(a.featured ? 1 : 0));
    }
    switch (_sort) {
      case _Sort.priceLow:
        base.sort((a, b) => a.price.compareTo(b.price));
      case _Sort.priceHigh:
        base.sort((a, b) => b.price.compareTo(a.price));
      case _Sort.featured:
        break;
    }
    return base;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final list = _list;

    final pills = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _Pill('All', _cat == null, () => setState(() => _cat = null)),
        _Pill('Laptops', _cat == Category.laptop, () => setState(() => _cat = Category.laptop)),
        _Pill('Phones', _cat == Category.phone, () => setState(() => _cat = Category.phone)),
      ]),
    );

    final sort = PopupMenuButton<_Sort>(
      tooltip: 'Sort',
      color: p.surface2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (v) => setState(() => _sort = v),
      itemBuilder: (_) => const [
        PopupMenuItem(value: _Sort.featured, child: Text('Featured')),
        PopupMenuItem(value: _Sort.priceLow, child: Text('Price: low to high')),
        PopupMenuItem(value: _Sort.priceHigh, child: Text('Price: high to low')),
      ],
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(
            switch (_sort) {
              _Sort.featured => 'Sort by',
              _Sort.priceLow => 'Price ↑',
              _Sort.priceHigh => 'Price ↓',
            },
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          ),
          const SizedBox(width: 6),
          Icon(Icons.keyboard_arrow_down_rounded, color: p.muted),
        ]),
      ),
    );

    final title = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Featured Products', style: AppText.title),
      const SizedBox(height: 4),
      Text.rich(TextSpan(
        style: AppText.body.copyWith(color: p.muted),
        children: [
          const TextSpan(text: 'Hand-picked picks just for you '),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Icon(Icons.favorite_rounded, size: 16, color: p.accent),
          ),
        ],
      )),
    ]);

    return SliverMainAxisGroup(slivers: [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: LayoutBuilder(builder: (context, c) {
            if (c.maxWidth >= 720) {
              return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(child: title),
                pills,
                const SizedBox(width: 10),
                sort,
              ]);
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              title,
              const SizedBox(height: 14),
              Row(children: [
                Flexible(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: pills)),
                const SizedBox(width: 8),
                sort,
              ]),
            ]);
          }),
        ),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ProductGridSliver(
        key: ValueKey('${_cat?.name}-${_sort.name}'),
        products: list,
        heroPrefix: 'home-feat',
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
    ]);
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, this.selected, this.onTap);
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Pressable(
      scale: 0.96,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected ? kBrandGradient : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(label,
            style: TextStyle(
              color: selected ? Colors.white : p.muted,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 14,
            )),
      ),
    );
  }
}

class _BrandRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: kBrands.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) => Pressable(
          onTap: () => Navigator.of(context).push(constrainedRoute(
            CatalogScreen(
              category: null,
              showBack: true,
              initialBrand: kBrands[i],
              heroPrefix: 'brand',
            ),
          )),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Text(kBrands[i], style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
      ),
    );
  }
}

class _TrustRow extends StatelessWidget {
  const _TrustRow();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    const items = [
      (Icons.verified_user_rounded, 'Warranty', 'On every device'),
      (Icons.local_shipping_rounded, 'Free delivery', 'Insured, tracked'),
      (Icons.autorenew_rounded, '7-day return', 'No questions'),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.border),
              ),
              child: Column(children: [
                Icon(items[i].$1, color: p.accent, size: 24),
                const SizedBox(height: 6),
                Text(items[i].$2,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                Text(items[i].$3,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.muted, fontSize: 12)),
              ]),
            ),
          ),
        ],
      ]),
    );
  }
}

/// Horizontal product row used by "Just landed", "Hot deals", "Recently viewed".
class _HRow extends StatelessWidget {
  const _HRow({required this.products, required this.prefix});
  final List<Product> products;
  final String prefix;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: cardHeightFor(200, MediaQuery.textScalerOf(context).scale(1)),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) => SizedBox(
          width: 200,
          child: ProductCard(product: products[i], heroPrefix: prefix),
        ),
      ),
    );
  }
}

/// Shows the newest in-progress order with a link to its tracking page.
class _ActiveOrderBanner extends StatelessWidget {
  const _ActiveOrderBanner();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final s = AppScope.of(context);
    return ValueListenableBuilder<List<Order>>(
      valueListenable: s.orders,
      builder: (_, orders, __) {
        final o = orders.where((x) => x.isActive).firstOrNull;
        if (o == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Pressable(
            scale: 0.99,
            onTap: () => openOrder(context, o.id),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: o.status.color.withValues(alpha: 0.10),
                border: Border.all(color: o.status.color.withValues(alpha: 0.45)),
              ),
              child: Row(children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: o.status.color.withValues(alpha: 0.2),
                  ),
                  child: Icon(o.status.icon, color: o.status.color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Order ${o.id} · ${o.status.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text('Arriving by ${fmtDate(o.eta)}',
                        style: TextStyle(color: p.muted, fontSize: 12.5)),
                  ]),
                ),
                Text('Track',
                    style: TextStyle(color: p.accent, fontWeight: FontWeight.w800, fontSize: 13.5)),
                Icon(Icons.chevron_right_rounded, color: p.accent),
              ]),
            ),
          ),
        );
      },
    );
  }
}
