import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../typography.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';
import '../widgets/header.dart';
import '../widgets/layout.dart';
import '../widgets/product_art.dart';
import '../widgets/product_card.dart';
import 'catalog.dart';
import 'orders.dart';

/// Home rails, computed once: the catalogue is static at runtime.
final List<Product> _deals = kProducts.where((e) => (e.discountPct ?? 0) > 0).toList()
  ..sort((a, b) => b.discountPct!.compareTo(a.discountPct!));

/// Most-reviewed in-stock products (a popularity proxy until real sales data).
final List<Product> _popular = (kProducts.where((e) => e.stock > 0).toList()
      ..sort((a, b) => b.reviews.compareTo(a.reviews)))
    .take(8)
    .toList(growable: false);

/// Newest catalogue entries (the list is kept in the order products were added).
final List<Product> _newest = kProducts.reversed.take(8).toList(growable: false);

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = context.pal;
    final deals = _deals;
    final wide = isWide(context);

    return Scaffold(
      backgroundColor: p.bg,
      body: Container(
        decoration: BoxDecoration(
          gradient: p.isDark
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
                  child: SectionHeader(title: 'Shop by category'),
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
                    child: SectionHeader(title: 'Hot deals', subtitle: 'Biggest price drops right now'),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 14)),
                SliverToBoxAdapter(child: _HRow(products: deals, prefix: 'home-deal')),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: SectionHeader(title: 'Popular right now', subtitle: 'Most reviewed by shoppers'),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 14)),
              SliverToBoxAdapter(child: _HRow(products: _popular, prefix: 'home-popular')),
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: SectionHeader(title: 'Shop by brand'),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              const SliverToBoxAdapter(child: _BrandRow()),
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: SectionHeader(title: 'New arrivals', subtitle: 'Latest additions to the store'),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 14)),
              SliverToBoxAdapter(child: _HRow(products: _newest, prefix: 'home-new')),
              SliverToBoxAdapter(
                child: ValueListenableBuilder<List<String>>(
                  valueListenable: s.recent,
                  builder: (_, ids, __) {
                    final viewed = ids.map(findProduct).whereType<Product>().toList();
                    if (viewed.isEmpty) return const SizedBox.shrink();
                    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const SizedBox(height: 28),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: SectionHeader(title: 'Recently viewed'),
                      ),
                      const SizedBox(height: 14),
                      _HRow(products: viewed, prefix: 'home-recent'),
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

/// Wide: search + bell + cart + avatar. Phone: logo and title with the same actions,
/// the search field sits underneath.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.wide});
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final actions = HeaderActions(avatar: wide, wishlist: !wide);

    if (wide) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
        child: Row(children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: HeaderSearch(onTap: () => openSearch(context)),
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
          const AppLogo(size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              header: true,
              child: Text('Gadget Mobile',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.titleSmall.copyWith(fontSize: 19, color: p.text)),
            ),
          ),
          actions,
        ]),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: HeaderSearch(onTap: () => openSearch(context)),
        ),
      ]),
    );
  }
}

// ───────────────────────── Hero banner ─────────────────────────

enum _Art { laptop, phones }

class _Banner {
  const _Banner({
    required this.badge,
    required this.badgeIcon,
    required this.lead,
    required this.highlight,
    required this.subtitle,
    required this.cta,
    required this.tab,
    required this.art,
  });
  final String badge, lead, highlight, subtitle, cta;
  final IconData badgeIcon;
  final int tab;
  final _Art art;
}

/// Banner slides. Prices and savings are worked out from the catalogue, so a
/// banner can never promise a price the shop doesn't have.
final List<_Banner> _banners = () {
  final cheapestLaptop = kProducts
      .where((p) => p.category == Category.laptop && p.stock > 0)
      .map((p) => p.price)
      .fold<int?>(null, (m, v) => m == null ? v : math.min(m, v));
  final bestPhoneSaving = kProducts
      .where((p) => p.category == Category.phone && p.oldPrice != null && p.stock > 0)
      .map((p) => p.oldPrice! - p.price)
      .fold<int>(0, math.max);
  return [
    if (cheapestLaptop != null)
      _Banner(
        badge: 'Best deal this month',
        badgeIcon: Icons.bolt_rounded,
        lead: 'Laptops from\n',
        highlight: baht(cheapestLaptop),
        subtitle: 'Built for work and play. Warranty included.',
        cta: 'Shop laptops',
        tab: 1,
        art: _Art.laptop,
      ),
    if (bestPhoneSaving > 0)
      _Banner(
        badge: 'Flagship phones',
        badgeIcon: Icons.local_offer_rounded,
        lead: 'Save up to\n',
        highlight: '${baht(bestPhoneSaving)} off',
        subtitle: 'Price drops on select flagship phones.',
        cta: 'Shop phones',
        tab: 2,
        art: _Art.phones,
      ),
    const _Banner(
      badge: 'New season',
      badgeIcon: Icons.auto_awesome_rounded,
      lead: 'Upgrade your\n',
      highlight: 'tech life',
      subtitle: 'The latest laptops and phones, delivered free.',
      cta: 'Shop now',
      tab: 1,
      art: _Art.laptop,
    ),
  ];
}();

class _HeroCarousel extends StatefulWidget {
  const _HeroCarousel();

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  late final PageController _controller = PageController();
  final _page = ValueNotifier<int>(0);
  Timer? _timer;
  bool _tickerOn = true;
  bool _paused = false; // the shopper pressed pause (WCAG 2.2.2)
  bool _touching = false; // a finger or mouse button is on the banner
  bool _reduceMotion = false;

  static const _interval = Duration(seconds: 5);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // False while the Home tab is hidden behind another tab.
    _tickerOn = TickerMode.of(context);
    // Reduced motion (an OS setting) still slides, but switches instantly
    // instead of animating; the pause button stops it altogether.
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void initState() {
    super.initState();
    _restartTimer();
  }

  /// Starts the countdown to the next slide again, e.g. after a manual swipe,
  /// so a slide the shopper just chose stays up for the full interval.
  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(_interval, (_) => _advance());
  }

  void _advance() {
    // Skip while hidden, paused or touched.
    if (!_tickerOn || _paused || _touching || !_controller.hasClients) return;
    _goTo((_page.value + 1) % _banners.length);
  }

  void _goTo(int i) {
    if (!_controller.hasClients) return;
    if (_reduceMotion) {
      _controller.jumpToPage(i);
    } else {
      _controller.animateToPage(i,
          duration: const Duration(milliseconds: 600), curve: Curves.easeInOutCubic);
    }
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
      final height = c.maxWidth >= 1100 ? 340.0 : (wide ? 300.0 : 232.0);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(
          height: height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(children: [
              Listener(
                onPointerDown: (_) => _touching = true,
                onPointerUp: (_) {
                  _touching = false;
                  _restartTimer();
                },
                onPointerCancel: (_) => _touching = false,
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _banners.length,
                  onPageChanged: (i) => _page.value = i,
                  itemBuilder: (_, i) => _BannerCard(banner: _banners[i]),
                ),
              ),
              // Slide dots: the current one is long; each can be tapped.
              Positioned(
                left: wide ? 45 : 17,
                bottom: wide ? 14 : 2,
                child: ValueListenableBuilder<int>(
                  valueListenable: _page,
                  builder: (_, cur, __) => Row(children: [
                    for (var i = 0; i < _banners.length; i++)
                      Pressable(
                        onTap: () {
                          _goTo(i);
                          _restartTimer();
                        },
                        semanticLabel: 'Slide ${i + 1} of ${_banners.length}',
                        toggled: cur == i,
                        focusRadius: 8,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 12),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: cur == i ? 22 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              color: cur == i ? Colors.white : Colors.white38,
                            ),
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
              // Pause / play: shows what pressing it will do.
              Positioned(
                right: 6,
                bottom: 2,
                child: Tooltip(
                  message: _paused ? 'Play slideshow' : 'Pause slideshow',
                  excludeFromSemantics: true,
                  child: Pressable(
                    onTap: () => setState(() {
                      _paused = !_paused;
                      if (!_paused) _restartTimer();
                    }),
                    semanticLabel: _paused ? 'Play banner slideshow' : 'Pause banner slideshow',
                    minSize: 48,
                    focusRadius: 16,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.22),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                      ),
                      child: Icon(
                        _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                        size: 16,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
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
  const _BannerCard({required this.banner});
  final _Banner banner;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final b = banner;
    return Pressable(
      scale: 0.995,
      onTap: () => s.tab.value = b.tab,
      semanticLabel: '${b.badge}. ${b.lead.trim()} ${b.highlight}. ${b.subtitle} ${b.cta}',
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        final wide = w >= 820;
        final chips = w >= 1100;
        return Stack(fit: StackFit.expand, children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF161048), Color(0xFF2E1A8A), Color(0xFF6D28D9), Color(0xFFA855F7)],
                stops: [0, 0.4, 0.78, 1],
              ),
            ),
          ),
          const RepaintBoundary(
            child: CustomPaint(isComplex: true, willChange: false, painter: _BannerBackdrop()),
          ),
          Positioned(
            left: wide ? w * 0.44 : w * 0.56,
            right: chips ? 214 : (wide ? 24 : 6),
            top: wide ? 14 : 22,
            bottom: wide ? 8 : 16,
            child: _BannerDevices(art: b.art),
          ),
          if (chips)
            const Positioned(
              right: 28,
              top: 0,
              bottom: 0,
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  _FeatureChip(Icons.verified_user_outlined, 'Official\nwarranty'),
                  SizedBox(height: 10),
                  _FeatureChip(Icons.local_shipping_outlined, 'Free\ndelivery'),
                  SizedBox(height: 10),
                  _FeatureChip(Icons.autorenew_rounded, '7-day\nreturns'),
                ]),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
                wide ? 48 : 20, wide ? 28 : 16, wide ? w * 0.54 : w * 0.42, wide ? 46 : 30),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: _BannerText(banner: b, wide: wide),
              ),
            ),
          ),
        ]);
      }),
    );
  }
}

/// Badge, two-tone headline, subtitle and the white call-to-action button.
class _BannerText extends StatelessWidget {
  const _BannerText({required this.banner, required this.wide});
  final _Banner banner;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final b = banner;
    final titleSize = wide ? 46.0 : 23.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(5, 5, 14, 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: wide ? 28 : 22,
              height: wide ? 28 : 22,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [Color(0xFFA855F7), Color(0xFF6D28D9)]),
              ),
              child: Icon(b.badgeIcon, size: wide ? 17 : 14, color: const Color(0xFFFDE047)),
            ),
            const SizedBox(width: 8),
            Text(b.badge,
                style: TextStyle(
                    color: Colors.white, fontSize: wide ? 15 : 12, fontWeight: FontWeight.w700)),
          ]),
        ),
        SizedBox(height: wide ? 18 : 10),
        Text.rich(
          TextSpan(children: [
            TextSpan(text: b.lead),
            TextSpan(
              text: b.highlight,
              style: TextStyle(
                foreground: Paint()
                  ..shader = const LinearGradient(
                    colors: [Color(0xFFF5D0FE), Color(0xFFC4B5FD)],
                  ).createShader(Rect.fromLTWH(0, 0, titleSize * 7, titleSize)),
              ),
            ),
          ]),
          style: TextStyle(
            color: Colors.white,
            fontSize: titleSize,
            height: 1.08,
            fontWeight: FontWeight.w800,
            letterSpacing: wide ? -1.2 : -0.5,
          ),
        ),
        SizedBox(height: wide ? 12 : 6),
        Text(b.subtitle,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: wide ? 19 : 12.5)),
        SizedBox(height: wide ? 24 : 12),
        Container(
          padding: EdgeInsets.symmetric(horizontal: wide ? 26 : 16, vertical: wide ? 14 : 9),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(b.cta,
                style: TextStyle(
                    color: const Color(0xFF4C1D95),
                    fontWeight: FontWeight.w800,
                    fontSize: wide ? 16.5 : 13.5)),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_rounded, size: wide ? 20 : 16, color: const Color(0xFF4C1D95)),
          ]),
        ),
      ],
    );
  }
}

/// Floating devices with a soft glow beneath them.
class _BannerDevices extends StatelessWidget {
  const _BannerDevices({required this.art});
  final _Art art;

  static const _laptop = DeviceArt(phone: false);
  static const _phones =
      DeviceArt(phone: true, accent: Color(0xFFA5B4FC), accent2: Color(0xFF7C3AED));

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth, h = c.maxHeight;
      final laptopFirst = art == _Art.laptop;
      return Stack(children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, 0.3),
                radius: 0.75,
                colors: [Color(0x55C084FC), Color(0x00C084FC)],
              ),
            ),
          ),
        ),
        // Narrow banners show just the main device.
        if (w < 260)
          Positioned.fill(child: laptopFirst ? _laptop : _phones)
        else if (laptopFirst) ...[
          Positioned(left: 0, top: 0, bottom: 0, width: w * 0.76, child: _laptop),
          Positioned(right: 0, top: h * 0.04, bottom: h * 0.06, width: w * 0.36, child: _phones),
        ] else ...[
          Positioned(left: 0, top: h * 0.16, bottom: h * 0.02, width: w * 0.58, child: _laptop),
          Positioned(right: w * 0.04, top: 0, bottom: 0, width: w * 0.5, child: _phones),
        ],
      ]);
    });
  }
}

/// Glass chip with an icon: the store's promises, on wide banners.
class _FeatureChip extends StatelessWidget {
  const _FeatureChip(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 168,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFF120A3A).withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(children: [
        Icon(icon, size: 24, color: Colors.white),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text,
              maxLines: 2,
              style: const TextStyle(
                  color: Colors.white, fontSize: 13.5, height: 1.25, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}

/// Soft light swooshes, a glow and a few fixed sparkles. Painted once and
/// cached (RepaintBoundary); no blur filters, which are slow on web.
class _BannerBackdrop extends CustomPainter {
  const _BannerBackdrop();

  static const _sparkles = [
    (0.50, 0.16), (0.62, 0.64), (0.86, 0.10), (0.40, 0.28),
    (0.94, 0.80), (0.70, 0.90), (0.57, 0.40), (0.78, 0.34),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final glow = Rect.fromCircle(center: Offset(w * 0.7, h * 0.12), radius: w * 0.42);
    canvas.drawOval(
      glow,
      Paint()
        ..shader = const RadialGradient(colors: [Color(0x40E879F9), Color(0x00E879F9)])
            .createShader(glow),
    );
    for (var i = 0; i < 4; i++) {
      final t = i / 4;
      final path = Path()
        ..moveTo(w * (0.34 + t * 0.1), h * 1.08)
        ..cubicTo(w * (0.5 + t * 0.05), h * (0.25 - t * 0.12), w * (0.8 + t * 0.04),
            h * (0.08 + t * 0.2), w * 1.06, h * (0.22 + t * 0.16));
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * (0.05 - t * 0.008)
          ..color = Colors.white.withValues(alpha: 0.03 + t * 0.012),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: 0.10 + t * 0.04),
      );
    }
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.6);
    for (final p in _sparkles) {
      canvas.drawCircle(Offset(w * p.$1, h * p.$2), 1.6, dot);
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
      _Cat('More', Icons.apps_rounded, (c, s) => openSearch(c)),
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
          const TextSpan(text: 'Hand-picked for you '),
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
      semanticLabel: label,
      toggled: selected,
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
  const _BrandRow();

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
            child: Text(kBrands[i], style: AppText.bodyStrong.copyWith(fontWeight: kBold)),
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
      (Icons.local_shipping_rounded, 'Free delivery', 'Standard, 2–3 days'),
      (Icons.autorenew_rounded, '7-day returns', 'Easy and tracked'),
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
      height: cardHeightFor(200, textScaleOf(context)),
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
        final c = o.status.colorOf(p);
        final when = o.overdueAt(DateTime.now())
            ? 'Awaiting a delivery update'
            : 'Arriving by ${fmtDate(o.eta)}';
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Pressable(
            scale: 0.99,
            semanticLabel: 'Order ${o.id}, ${o.status.label}. $when. Track order',
            onTap: () => openOrder(context, o.id),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: c.withValues(alpha: 0.10),
                border: Border.all(color: c.withValues(alpha: 0.45)),
              ),
              child: Row(children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: c.withValues(alpha: 0.2),
                  ),
                  child: Icon(o.status.icon, color: c, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Order ${o.id} · ${o.status.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodyStrong.copyWith(fontWeight: kExtraBold)),
                    const SizedBox(height: 2),
                    Text(when, style: AppText.caption.copyWith(color: p.muted)),
                  ]),
                ),
                Text('Track', style: AppText.buttonSmall.copyWith(color: p.accent)),
                Icon(Icons.chevron_right_rounded, color: p.accent),
              ]),
            ),
          ),
        );
      },
    );
  }
}
